import { Controller } from "@hotwired/stimulus";
import { Turbo } from "@hotwired/turbo-rails";
import { drag } from "d3-drag";
import {
  forceCollide, forceLink, forceManyBody, forceRadial, forceSimulation, forceX, forceY,
  type ForceLink, type ForceRadial, type Simulation,
} from "d3-force";
import { select, type Selection } from "d3-selection";
import "d3-transition";
import { zoom, zoomIdentity, zoomTransform, type D3ZoomEvent, type ZoomBehavior } from "d3-zoom";
import TagGraphModel, {
  endId, wrapLabel, type GraphData, type GraphLink, type GraphNode,
} from "./tag_graph_model";

/** Distance between the rings around the focused tag. */
const RING_GAP = 150;
const LINK_DISTANCE = 110;
/** Reheating while dragging, such that the other tags react to it. */
const DRAG_ALPHA_TARGET = 0.3;
/** Pull back to where the layout settled, e.g. after dragging a tag. */
const HOME_STRENGTH = 0.5;
/** Ticks to compute a layout at once, i.e. without animating it. */
const SETTLE_TICKS = 300;
/** Pointer movement (px) after which pressing a tag drags it instead of opening it. */
const CLICK_DISTANCE = 4;

const MIN_ZOOM = 0.25;
const MAX_ZOOM = 3;
const MIN_READABLE_ZOOM = 0.7;
const MAX_FIT_ZOOM = 1.6;
const ZOOM_STEP = 1.3;
const CAMERA_DURATION = 600;
/** Delay before a hover highlight ends, see hoverEndsSoon(). */
const UNHOVER_DELAY = 120;

type NodeSelection = Selection<SVGAElement, GraphNode, SVGGElement, unknown>;
type LinkSelection = Selection<SVGGElement, GraphLink, SVGGElement, unknown>;

/**
 * Renders an explorable graph of tags as SVG with D3.
 *
 * The focused tag sits in the centre, the other tags on rings around it
 * according to their distance (d3-force). Clicking a tag focuses it and loads
 * its neighbourhood into the details frame given by the `frame` value; once
 * loaded, the new tags grow out of it (see `dataTargetConnected`). Without a
 * frame (e.g. on the edit page), tags are plain links.
 *
 * Tags can be dragged around and spring back. Clicking a link folds away
 * everything behind it, clicking it again unfolds it.
 *
 * The look is defined in tag_graph.scss; this controller only sets classes.
 */
export default class TagGraphController extends Controller<HTMLElement> {
  static targets = ["svg", "viewport", "links", "nodes", "data"];
  static values = {
    edit: { type: Boolean, default: false },
    frame: String,
    params: Object,
  };

  declare readonly svgTarget: SVGSVGElement;
  declare readonly hasSvgTarget: boolean;
  declare readonly viewportTarget: SVGGElement;
  declare readonly linksTarget: SVGGElement;
  declare readonly nodesTarget: SVGGElement;
  declare readonly dataTargets: HTMLElement[];
  declare readonly editValue: boolean;
  declare readonly frameValue: string;
  declare readonly paramsValue: Record<string, string>;

  private model = new TagGraphModel();
  private simulation?: Simulation<GraphNode, GraphLink>;
  private zoomBehavior?: ZoomBehavior<SVGSVGElement, unknown>;
  private resizeObserver?: ResizeObserver;
  private size?: { width: number; height: number };
  private unhoverTimer?: number;
  /** Whether tags are looking for new places, see settle(). */
  private relayouting = false;
  private readonly reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

  connect(): void {
    if (!this.hasSvgTarget) return;

    this.model = new TagGraphModel();
    this.simulation = forceSimulation<GraphNode, GraphLink>()
      .stop()
      .force("link", forceLink<GraphNode, GraphLink>().id(n => n.id).distance(LINK_DISTANCE))
      .force("charge", forceManyBody<GraphNode>().strength(-400).distanceMax(500))
      .force("collide", forceCollide<GraphNode>(n => n.radius))
      .force("ring", forceRadial<GraphNode>(n => ringRadius(n.distance))
        .strength(n => (n.distance === 0 ? 1 : 0.4)))
      .force("homeX", forceX<GraphNode>(n => n.home?.x ?? 0)
        .strength(n => (n.home ? HOME_STRENGTH : 0)))
      .force("homeY", forceY<GraphNode>(n => n.home?.y ?? 0)
        .strength(n => (n.home ? HOME_STRENGTH : 0)))
      .on("tick", () => {
        this.draw();
      })
      .on("end", () => {
        if (this.relayouting) this.settle();
      });

    this.zoomBehavior = zoom<SVGSVGElement, unknown>()
      .scaleExtent([MIN_ZOOM, MAX_ZOOM])
      .on("zoom", (event: D3ZoomEvent<SVGSVGElement, unknown>) => {
        this.viewportTarget.setAttribute("transform", event.transform.toString());
      });
    select(this.svgTarget).call(this.zoomBehavior).on("dblclick.zoom", null);

    this.size = undefined;
    this.resizeObserver = new ResizeObserver(() => {
      this.keepCentreOnResize();
    });
    this.resizeObserver.observe(this.svgTarget);

    // target callbacks run before connect(), see dataTargetConnected()
    this.dataTargets.forEach((element) => {
      this.dataTargetConnected(element);
    });
  }

  disconnect(): void {
    this.simulation?.stop();
    this.simulation = undefined;
    this.resizeObserver?.disconnect();
    if (this.hasSvgTarget) select(this.svgTarget).on(".zoom", null);
    window.clearTimeout(this.unhoverTimer);
  }

  /**
   * Graph data of a focused tag, rendered by the server, e.g. when the details
   * frame has loaded another tag: merges its neighbourhood and focuses it.
   */
  dataTargetConnected(element: HTMLElement): void {
    if (!this.simulation) return;

    const id = element.dataset.focus ?? "";
    const data = JSON.parse(element.dataset.graph ?? "{}") as GraphData;
    const first = this.model.nodes.size === 0;
    const moved = id !== this.model.focusId;
    const changed = this.model.merge(data, this.model.nodes.get(id));
    if (!changed && !moved) return;

    this.focus(id, { animate: !first, centre: moved && !first });
    if (first) this.fitView(false);
  }

  zoomIn(): void {
    this.zoomBy(ZOOM_STEP);
  }

  zoomOut(): void {
    this.zoomBy(1 / ZOOM_STEP);
  }

  fit(): void {
    this.fitView(true);
  }

  private focus(id: string, { animate, centre }: { animate: boolean; centre: boolean }): void {
    this.model.focus(id);
    this.render();
    this.simulate(animate);
    const node = this.model.nodes.get(id);
    if (centre && node) this.centreOn(node);
  }

  private toggleFold(link: GraphLink): void {
    this.model.toggleFold(link);
    this.hover(null);
    this.render();
    this.simulate(true);
  }

  /** Opens a tag: focuses it and loads its details into the frame. */
  private open(event: MouseEvent, node: GraphNode): void {
    const modified = event.button !== 0 || event.metaKey || event.ctrlKey
      || event.shiftKey || event.altKey;
    // on the edit page or in a new tab, the link works as usual
    if (this.editValue || !this.frameValue || modified) return;

    event.preventDefault();
    if (node.id === this.model.focusId) {
      this.centreOn(node);
      return;
    }
    this.focus(node.id, { animate: true, centre: true });
    Turbo.visit(this.urlFor(node.id), { frame: this.frameValue, action: "advance" });
  }

  /** Binds the visible tags and links to SVG elements (D3 data join). */
  private render(): void {
    const foldable = new Map([...this.model.links.values()]
      .map(l => [l.id, this.model.isFoldable(l)]));

    this.links()
      .data(this.model.visibleLinks(), l => l.id)
      .join((enter) => {
        const group = enter.append("g").attr("class", "tag-link");
        group.append("line").attr("class", "tag-link-hit");
        group.append("line").attr("class", "tag-link-line");
        return group
          .on("click", (_event: MouseEvent, link) => {
            this.toggleFold(link);
          })
          .on("keydown", (event: KeyboardEvent, link) => {
            if (event.key !== "Enter" && event.key !== " ") return;
            event.preventDefault();
            this.toggleFold(link);
          });
      })
      .classed("is-foldable", l => foldable.get(l.id) ?? false)
      .classed("is-folded", l => this.model.isFolded(l))
      .attr("role", l => (foldable.get(l.id) ? "button" : null))
      .attr("tabindex", l => (foldable.get(l.id) ? -1 : null))
      .attr("aria-expanded", l => (foldable.get(l.id) ? String(!this.model.isFolded(l)) : null))
      .attr("aria-label", l => (foldable.get(l.id) ? this.foldLabel(l) : null));

    this.nodes()
      .data(this.model.visibleNodes(), n => n.id)
      .join((enter) => {
        const node = enter.append<SVGAElement>("a")
          .attr("class", "tag-node")
          .attr("href", n => this.urlFor(n.id))
          .attr("aria-label", n => n.label)
          .each(function () {
            exposeHrefAsString(this);
          });
        // invisible, larger circle such that the gap to the label is part of the tag
        node.append("circle").attr("class", "tag-node-hit");
        node.append("circle").attr("class", "tag-node-dot");
        node.append("text").attr("class", "tag-node-label")
          .selectAll("tspan")
          .data(n => wrapLabel(n.label))
          .join("tspan")
          .attr("x", 0)
          .attr("dy", (_line, i) => (i === 0 ? 0 : "1.15em"))
          .text(line => line);
        node.append("text").attr("class", "tag-node-badge").attr("aria-hidden", "true");
        return node
          .call(this.dragBehaviour())
          .on("click", (event: MouseEvent, n) => {
            this.open(event, n);
          })
          .on("mouseenter focus", (_event, n) => {
            this.hover(n.id);
          })
          .on("mouseleave blur", () => {
            this.hoverEndsSoon();
          });
      })
      .classed("distance-0", n => n.distance === 0)
      .classed("distance-1", n => n.distance === 1)
      .classed("distance-2", n => n.distance >= 2)
      .attr("aria-current", n => (n.distance === 0 ? "true" : null))
      .each(function (n) {
        n.radius = collisionRadius(this);
      })
      .select(".tag-node-badge")
      .text(n => badge(this.model.foldedCount(n.id)));
  }

  /** Moves the SVG elements to the positions computed by d3-force. */
  private draw(): void {
    this.nodes().attr("transform", n => `translate(${n.x ?? 0},${n.y ?? 0})`);
    this.links().selectAll<SVGLineElement, GraphLink>("line")
      .attr("x1", l => position(l.source).x)
      .attr("y1", l => position(l.source).y)
      .attr("x2", l => position(l.target).x)
      .attr("y2", l => position(l.target).y);
  }

  /** (Re)starts d3-force with the visible graph, centred on the focused tag. */
  private simulate(animate: boolean): void {
    const simulation = this.simulation;
    const focus = this.model.focusId === undefined
      ? undefined
      : this.model.nodes.get(this.model.focusId);
    if (!simulation || !focus) return;

    // the layout changes, i.e. tags have to find new places
    this.model.nodes.forEach((node) => {
      node.home = undefined;
    });
    simulation.nodes(this.model.visibleNodes());
    (simulation.force("link") as ForceLink<GraphNode, GraphLink>)
      .links(this.model.visibleLinks());
    (simulation.force("ring") as ForceRadial<GraphNode>)
      .x(focus.x ?? 0)
      .y(focus.y ?? 0);

    if (animate && !this.reducedMotion.matches) {
      this.relayouting = true;
      simulation.alpha(0.7).restart();
      return;
    }
    simulation.alpha(1).tick(SETTLE_TICKS);
    this.draw();
    this.settle();
  }

  /**
   * Remembers where the tags are once the layout has settled after a change,
   * such that they spring back there (but not after dragging).
   */
  private settle(): void {
    const simulation = this.simulation;
    if (!simulation) return;

    this.relayouting = false;
    simulation.nodes().forEach((node) => {
      node.home = { x: node.x ?? 0, y: node.y ?? 0 };
    });
    // forces read the homes when (re)initialised with the nodes
    simulation.nodes(simulation.nodes());
  }

  /**
   * Dragging pins the tag to the pointer and reheats the simulation such that
   * the others follow; once released, the forces pull it back.
   */
  private dragBehaviour() {
    return drag<SVGAElement, GraphNode>()
      .clickDistance(CLICK_DISTANCE)
      .on("start", (event: { active: number }, node) => {
        if (!event.active) this.simulation?.alphaTarget(DRAG_ALPHA_TARGET).restart();
        node.fx = node.x;
        node.fy = node.y;
        this.svgTarget.classList.add("is-dragging");
      })
      .on("drag", (event: { x: number; y: number }, node) => {
        node.fx = event.x;
        node.fy = event.y;
      })
      .on("end", (event: { active: number }, node) => {
        if (!event.active) this.simulation?.alphaTarget(0);
        node.fx = null;
        node.fy = null;
        this.svgTarget.classList.remove("is-dragging");
      });
  }

  /** Highlights the given tag together with its neighbours. */
  private hover(id: string | null): void {
    window.clearTimeout(this.unhoverTimer);
    const neighbours = id === null ? new Set<string>() : this.model.neighbours(id);

    this.svgTarget.classList.toggle("is-hovering", id !== null);
    this.nodes()
      .classed("is-hovered", n => n.id === id)
      .classed("is-highlighted", n => neighbours.has(n.id));
    this.links()
      .classed("is-highlighted", l => endId(l.source) === id || endId(l.target) === id);
  }

  /**
   * A tag's circle and its label are separate shapes. Ending the highlight
   * only after a short delay avoids flickering when moving between them.
   */
  private hoverEndsSoon(): void {
    window.clearTimeout(this.unhoverTimer);
    this.unhoverTimer = window.setTimeout(() => {
      this.hover(null);
    }, UNHOVER_DELAY);
  }

  private centreOn(node: GraphNode): void {
    const behaviour = this.zoomBehavior;
    if (!behaviour) return;

    select(this.svgTarget).transition().duration(this.duration(CAMERA_DURATION))
      .call((t) => {
        behaviour.translateTo(t, node.x ?? 0, node.y ?? 0);
      });
  }

  private zoomBy(factor: number): void {
    const behaviour = this.zoomBehavior;
    if (!behaviour) return;

    select(this.svgTarget).transition().duration(this.duration(200))
      .call((t) => {
        behaviour.scaleBy(t, factor);
      });
  }

  /**
   * Fits the graph into the view. If the labels would become too small to
   * read (e.g. on phones), the view is centred on the focused tag at the
   * smallest readable zoom instead.
   */
  private fitView(animate: boolean): void {
    const nodes = this.model.visibleNodes();
    const behaviour = this.zoomBehavior;
    if (!behaviour || nodes.length === 0) return;

    const { width, height } = this.svgTarget.getBoundingClientRect();
    const padding = Math.min(60, width / 10);
    const xs = nodes.flatMap(n => [(n.x ?? 0) - n.radius, (n.x ?? 0) + n.radius]);
    const ys = nodes.flatMap(n => [(n.y ?? 0) - n.radius, (n.y ?? 0) + n.radius]);
    const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];

    let zoomLevel = Math.min(MAX_FIT_ZOOM,
      (width - 2 * padding) / Math.max(1, x1 - x0),
      (height - 2 * padding) / Math.max(1, y1 - y0));
    let centre = { x: (x0 + x1) / 2, y: (y0 + y1) / 2 };
    const focus = nodes.find(n => n.distance === 0);
    if (zoomLevel < MIN_READABLE_ZOOM && focus) {
      zoomLevel = MIN_READABLE_ZOOM;
      centre = { x: focus.x ?? 0, y: focus.y ?? 0 };
    }

    const transform = zoomIdentity
      .translate(width / 2 - centre.x * zoomLevel, height / 2 - centre.y * zoomLevel)
      .scale(zoomLevel);
    if (animate) {
      select(this.svgTarget).transition().duration(this.duration(400))
        .call((t) => {
          behaviour.transform(t, transform);
        });
    }
    else {
      behaviour.transform(select(this.svgTarget), transform);
    }
  }

  /** Keeps the centre of the view in place when the graph area is resized. */
  private keepCentreOnResize(): void {
    const { width, height } = this.svgTarget.getBoundingClientRect();
    if (this.size && this.zoomBehavior) {
      const { k } = zoomTransform(this.svgTarget);
      this.zoomBehavior.translateBy(select(this.svgTarget),
        (width - this.size.width) / 2 / k, (height - this.size.height) / 2 / k);
    }
    this.size = { width, height };
  }

  private nodes(): NodeSelection {
    return select(this.nodesTarget).selectAll<SVGAElement, GraphNode>("a.tag-node");
  }

  private links(): LinkSelection {
    return select(this.linksTarget).selectAll<SVGGElement, GraphLink>("g.tag-link");
  }

  private urlFor(id: string): string {
    return this.editValue ? Routes.edit_tag_path(id) : Routes.tag_path(id, this.paramsValue);
  }

  private foldLabel(link: GraphLink): string {
    const template = this.model.isFolded(link)
      ? this.svgTarget.dataset.unfoldLabel
      : this.svgTarget.dataset.foldLabel;
    return (template ?? "").replace("%{tag}", this.model.foldRoot(link)?.label ?? "");
  }

  private duration(ms: number): number {
    return this.reducedMotion.matches ? 0 : ms;
  }
}

function ringRadius(distance: number): number {
  return (Number.isFinite(distance) ? distance : 4) * RING_GAP;
}

/** Space a tag and its label take up, such that labels do not overlap. */
function collisionRadius(node: SVGAElement): number {
  const box = node.getBBox();
  return Math.max(24, (Math.max(box.width, box.height) / 2) * 0.8);
}

function position(end: string | number | GraphNode): { x: number; y: number } {
  return typeof end === "object" ? { x: end.x ?? 0, y: end.y ?? 0 } : { x: 0, y: 0 };
}

/**
 * Turbo 8.0.23 reads `link.href` as a string, but SVG links have an
 * SVGAnimatedString there, so clicking or hovering them throws. Fixed in
 * Turbo's main branch (hotwired/turbo#1510), remove once released.
 */
function exposeHrefAsString(link: SVGAElement): void {
  Object.defineProperty(link, "href", { get: () => link.getAttribute("href") ?? "" });
}

function badge(count: number): string {
  return count > 0 ? `+${count}` : "";
}

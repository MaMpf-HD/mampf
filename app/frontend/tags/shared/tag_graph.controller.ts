import { Controller } from "@hotwired/stimulus";
import { Turbo } from "@hotwired/turbo-rails";
import cytoscape, { type Core, type ElementDefinition, type Position } from "cytoscape";
import graphStyle from "./tag_graph.cycss?raw";
import TagGraphSprings from "./tag_graph_springs";

type NodeData = { id: string; label: string; distance: 0 | 1 | 2 };
type EdgeData = { id: string; source: string; target: string };
type GraphElement = { data: NodeData | EdgeData };

type Layout = {
  positions: Record<string, Position>;
  labelClasses: Record<string, string>;
};

const MIN_RING_1_RADIUS = 150;
const MIN_RING_GAP = 140;
const RING_1_NODE_SPACING = 36;
const RING_2_NODE_SPACING = 24;

const MIN_READABLE_ZOOM = 0.7;
const MAX_FIT_ZOOM = 1.6;
const ZOOM_STEP = 1.3;
const WHEEL_ZOOM_SPEED = 0.0015;
const PINCH_ZOOM_SPEED = 0.01;
const WHEEL_LINE_HEIGHT = 16;
const UNFOCUS_DELAY_MS = 120;

/**
 * Renders the neighbourhood graph of a tag with Cytoscape.
 *
 * The tag itself sits in the centre, directly related tags on an inner ring
 * and tags two steps away on an outer ring, each placed close to the tags
 * they are related to. Clicking (or tapping) a tag opens it, optionally only
 * inside the Turbo Frame given by the `frame` value. Tags can be dragged
 * around and spring back once released, see TagGraphSprings.
 *
 * The look is defined in tag_graph.cycss; this controller only sets classes.
 */
export default class TagGraphController extends Controller<HTMLElement> {
  static targets = ["canvas"];
  static values = {
    elements: Array,
    edit: { type: Boolean, default: false },
    frame: String,
    params: Object,
  };

  declare readonly canvasTarget: HTMLElement;
  declare readonly hasCanvasTarget: boolean;
  declare readonly elementsValue: GraphElement[];
  declare readonly editValue: boolean;
  declare readonly frameValue: string;
  declare readonly paramsValue: Record<string, string>;

  private cy?: Core;
  private resizeObserver?: ResizeObserver;
  private springs?: TagGraphSprings;
  private focusedId: string | null = null;
  private unfocusTimer?: number;

  connect(): void {
    if (!this.hasCanvasTarget) return;

    // remove stale Cytoscape DOM from a page restored from the Turbo cache
    this.canvasTarget.replaceChildren();

    const cy = cytoscape({
      container: this.canvasTarget,
      elements: buildElements(this.elementsValue),
      layout: { name: "preset" },
      minZoom: 0.25,
      maxZoom: 3,
      boxSelectionEnabled: false,
      autounselectify: true,
    });
    cy.style(graphStyle);
    this.cy = cy;

    this.fitGraph(false);
    this.bindEvents(cy);
    this.springs = new TagGraphSprings(cy);

    // Cytoscape's own wheel zoom is too abrupt, see zoomWithWheel()
    this.element.addEventListener("wheel", this.zoomWithWheel, { capture: true, passive: false });
    this.resizeObserver = new ResizeObserver(() => {
      cy.resize();
      this.fitGraph(false);
    });
    this.resizeObserver.observe(this.canvasTarget);
  }

  disconnect(): void {
    this.element.removeEventListener("wheel", this.zoomWithWheel, { capture: true });
    this.resizeObserver?.disconnect();
    window.clearTimeout(this.unfocusTimer);
    this.focusedId = null;
    this.springs?.destroy();
    this.springs = undefined;
    this.cy?.destroy();
    this.cy = undefined;
  }

  zoomIn(): void {
    this.zoomBy(ZOOM_STEP);
  }

  zoomOut(): void {
    this.zoomBy(1 / ZOOM_STEP);
  }

  fit(): void {
    this.fitGraph(true);
  }

  /**
   * Label and node are both hoverable, but the gap between them is not.
   * Hence, leaving a node only removes the highlight after a short delay, such
   * that moving from the label to the node (or vice versa) does not flicker.
   */
  private bindEvents(cy: Core): void {
    cy.on("mouseover", "node", (event) => {
      window.clearTimeout(this.unfocusTimer);
      this.focus(event.target.id());
      this.canvasTarget.classList.add("is-pointing");
    });
    cy.on("mouseout", "node", () => {
      this.canvasTarget.classList.remove("is-pointing");
      this.unfocusSoon();
    });
    cy.on("grab", "node", () => {
      this.canvasTarget.classList.add("is-grabbing");
    });
    // the tag springs back, away from the pointer
    cy.on("free", "node", () => {
      this.canvasTarget.classList.remove("is-grabbing", "is-pointing");
      this.unfocusSoon();
    });
    cy.on("tap", "node", (event) => {
      this.open(event.target.id());
    });
  }

  private unfocusSoon(): void {
    window.clearTimeout(this.unfocusTimer);
    this.unfocusTimer = window.setTimeout(() => {
      this.focus(null);
    }, UNFOCUS_DELAY_MS);
  }

  private open(tagId: string): void {
    if (this.editValue) {
      Turbo.visit(Routes.edit_tag_path(tagId));
      return;
    }

    const url = Routes.tag_path(tagId, this.paramsValue);
    if (this.frameValue) {
      Turbo.visit(url, { frame: this.frameValue, action: "advance" });
    }
    else {
      Turbo.visit(url);
    }
  }

  /** Highlights the given node together with its neighbours. */
  private focus(nodeId: string | null): void {
    const cy = this.cy;
    if (!cy || nodeId === this.focusedId) return;

    this.focusedId = nodeId;
    cy.batch(() => {
      cy.elements().removeClass("faded highlighted hovered");
      if (!nodeId) return;

      const node = cy.getElementById(nodeId);
      const neighbourhood = node.closedNeighborhood();
      cy.elements().not(neighbourhood).addClass("faded");
      neighbourhood.addClass("highlighted");
      node.addClass("hovered");
    });
  }

  /**
   * Zooms proportionally to the scroll distance, such that a mouse wheel zooms
   * in small steps and a touchpad zooms smoothly. Pinching on a touchpad
   * fires wheel events with `ctrlKey` and small deltas.
   */
  private readonly zoomWithWheel = (event: WheelEvent): void => {
    const cy = this.cy;
    if (!cy || !(event.target instanceof Node) || !this.canvasTarget.contains(event.target)) {
      return;
    }
    event.preventDefault();
    event.stopPropagation();

    const delta = event.deltaMode === WheelEvent.DOM_DELTA_LINE
      ? event.deltaY * WHEEL_LINE_HEIGHT
      : event.deltaY;
    const speed = event.ctrlKey ? PINCH_ZOOM_SPEED : WHEEL_ZOOM_SPEED;
    const rect = this.canvasTarget.getBoundingClientRect();
    cy.zoom({
      level: cy.zoom() * Math.exp(-delta * speed),
      renderedPosition: { x: event.clientX - rect.left, y: event.clientY - rect.top },
    });
  };

  private zoomBy(factor: number): void {
    if (!this.cy) return;

    this.cy.animate({
      zoom: {
        level: this.cy.zoom() * factor,
        position: centreOf(this.cy.extent()),
      },
    }, { duration: 200 });
  }

  /**
   * Fits the graph into the canvas. If the labels would become too small to
   * read (e.g. on phones), the graph is centred on the tag at the smallest
   * readable zoom instead; the outer ring can then be reached by panning.
   */
  private fitGraph(animate: boolean): void {
    const cy = this.cy;
    if (!cy) return;

    const padding = Math.min(60, this.canvasTarget.clientWidth / 10);
    const box = cy.elements().boundingBox();
    const fittedZoom = this.fitZoom(box, padding);

    let zoom = Math.min(fittedZoom, MAX_FIT_ZOOM);
    let centre = centreOf(box);
    const tag = cy.nodes(".distance-0").first();
    if (fittedZoom < MIN_READABLE_ZOOM && tag.nonempty()) {
      const innerBox = cy.nodes(".distance-0, .distance-1").boundingBox();
      zoom = Math.min(this.fitZoom(innerBox, padding), MIN_READABLE_ZOOM);
      centre = tag.position();
    }

    const viewport = {
      zoom,
      pan: {
        x: this.canvasTarget.clientWidth / 2 - centre.x * zoom,
        y: this.canvasTarget.clientHeight / 2 - centre.y * zoom,
      },
    };
    if (animate) {
      cy.animate(viewport, { duration: 300 });
    }
    else {
      cy.viewport(viewport);
    }
  }

  /** Zoom level at which the given bounding box fits into the canvas. */
  private fitZoom(box: { w: number; h: number }, padding: number): number {
    const width = this.canvasTarget.clientWidth - 2 * padding;
    const height = this.canvasTarget.clientHeight - 2 * padding;
    if (box.w <= 0 || box.h <= 0) return MAX_FIT_ZOOM;

    return Math.max(0.01, Math.min(width / box.w, height / box.h));
  }
}

function isNode(data: NodeData | EdgeData): data is NodeData {
  return !("source" in data);
}

function centreOf(box: { x1: number; x2: number; y1: number; y2: number }): Position {
  return { x: (box.x1 + box.x2) / 2, y: (box.y1 + box.y2) / 2 };
}

/** Adds positions and the classes used in tag_graph.cycss to the elements. */
function buildElements(elements: GraphElement[]): ElementDefinition[] {
  const { positions, labelClasses } = computeLayout(elements);
  return elements.map(({ data }) => {
    if (!isNode(data)) return { group: "edges", data };

    const classes = [`distance-${data.distance}`, labelClasses[data.id]].filter(Boolean);
    return { group: "nodes", data, position: positions[data.id], classes };
  });
}

/**
 * Concentric layout: the tag in the centre, related tags on the inner ring
 * (ordered such that tags related to each other are adjacent) and tags of
 * distance two on the outer ring, each placed close to the angle of its
 * neighbours on the inner ring.
 */
function computeLayout(elements: GraphElement[]): Layout {
  const nodes = elements.map(e => e.data).filter(isNode);
  const neighbours = new Map<string, Set<string>>(nodes.map(n => [n.id, new Set()]));
  elements.map(e => e.data).forEach((data) => {
    if (isNode(data)) return;
    neighbours.get(data.source)?.add(data.target);
    neighbours.get(data.target)?.add(data.source);
  });
  const byDistance = (distance: number) =>
    nodes.filter(n => n.distance === distance).map(n => n.id);

  const positions: Record<string, Position> = {};
  byDistance(0).forEach((id) => {
    positions[id] = { x: 0, y: 0 };
  });

  const ring1 = orderRing(byDistance(1), neighbours);
  const radius1 = Math.max(MIN_RING_1_RADIUS, (ring1.length * RING_1_NODE_SPACING) / (2 * Math.PI));
  const angles = new Map<string, number>();
  ring1.forEach((id, i) => {
    const angle = -Math.PI / 2 + (2 * Math.PI * i) / ring1.length;
    angles.set(id, angle);
    positions[id] = polar(radius1, angle);
  });

  const ring2 = byDistance(2).map((id) => {
    const parentAngles = [...(neighbours.get(id) ?? [])]
      .filter(p => angles.has(p))
      .map(p => angles.get(p) as number);
    return { id, target: meanAngle(parentAngles) };
  }).sort((a, b) => a.target - b.target);

  const labelClasses: Record<string, string> = {};
  if (ring2.length > 0) {
    const radius2 = Math.max(radius1 + MIN_RING_GAP,
      (ring2.length * RING_2_NODE_SPACING) / (2 * Math.PI));
    const step = (2 * Math.PI) / ring2.length;
    // rotate the evenly spaced ring such that nodes are close to their targets
    const offset = meanAngle(ring2.map(({ target }, i) => target - i * step));
    ring2.forEach(({ id }, i) => {
      const angle = offset + i * step;
      positions[id] = polar(radius2, angle);
      labelClasses[id] = outwardLabelClass(angle);
    });
  }

  return { positions, labelClasses };
}

/**
 * Greedily orders the related tags such that tags sharing many neighbours end
 * up next to each other, which reduces edge crossings.
 */
function orderRing(ids: string[], neighbours: Map<string, Set<string>>): string[] {
  if (ids.length < 3) return ids;

  const neighboursOf = (id: string) => neighbours.get(id) ?? new Set<string>();
  const affinity = (a: string, b: string) => {
    let score = neighboursOf(a).has(b) ? 2 : 0;
    neighboursOf(a).forEach((n) => {
      if (neighboursOf(b).has(n)) score += 1;
    });
    return score;
  };

  const start = ids.reduce((best, id) =>
    neighboursOf(id).size > neighboursOf(best).size ? id : best);
  const ordered = [start];
  const remaining = new Set(ids.filter(id => id !== start));
  while (remaining.size > 0) {
    const last = ordered[ordered.length - 1];
    const next = [...remaining].reduce((best, id) =>
      affinity(last, id) > affinity(last, best) ? id : best);
    ordered.push(next);
    remaining.delete(next);
  }
  return ordered;
}

/** Labels on the outer ring point away from the centre. */
function outwardLabelClass(angle: number): string {
  const cos = Math.cos(angle);
  if (cos > 0.35) return "label-right";
  if (cos < -0.35) return "label-left";
  return Math.sin(angle) < 0 ? "label-top" : "label-bottom";
}

function polar(radius: number, angle: number): Position {
  return { x: radius * Math.cos(angle), y: radius * Math.sin(angle) };
}

function meanAngle(angles: number[]): number {
  const x = angles.reduce((sum, a) => sum + Math.cos(a), 0);
  const y = angles.reduce((sum, a) => sum + Math.sin(a), 0);
  return Math.atan2(y, x);
}

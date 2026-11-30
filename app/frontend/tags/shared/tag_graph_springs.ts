import type { Core, NodeCollection, NodeSingular, Position } from "cytoscape";

/** Pull of a node towards its rest position (per second squared). */
const STIFFNESS = 170;
/**
 * Friction (per second). Critical damping would be 2·√STIFFNESS ≈ 26, a
 * smaller value lets nodes overshoot their rest position a bit.
 */
const DAMPING = 13;
/**
 * Share of the dragged node's displacement that nodes follow, indexed by
 * their distance to it in the graph. Nodes further away stay where they are.
 */
const FOLLOW_BY_HOPS = [1, 0.4, 0.15];
/** Below this distance (px) and speed (px/s), a node counts as resting. */
const REST_DISTANCE = 0.2;
const REST_SPEED = 2;
/** Longest physics step (s), longer frames are split up. */
const MAX_STEP = 1 / 120;
/** Longest frame (s) taken into account, e.g. after switching tabs. */
const MAX_FRAME = 1 / 20;

/**
 * Lets the user drag tags around in the graph: the tag's neighbours follow
 * like attached by springs and once released, all tags spring back to their
 * place in the layout.
 *
 * Every node is a damped spring towards its target: the rest position from
 * the layout, shifted by a share of the dragged node's displacement.
 */
export default class TagGraphSprings {
  private readonly rest = new Map<string, Position>();
  private readonly velocity = new Map<string, Position>();
  private follow = new Map<string, number>();
  private dragged: NodeSingular | null = null;
  private frame?: number;
  private lastTime?: number;
  private readonly reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

  constructor(private readonly cy: Core) {
    cy.nodes().forEach((node) => {
      this.rest.set(node.id(), { ...node.position() });
      this.velocity.set(node.id(), { x: 0, y: 0 });
    });

    cy.on("grab", "node", (event) => {
      this.grab(event.target as NodeSingular);
    });
    cy.on("drag", "node", () => {
      this.start();
    });
    cy.on("free", "node", () => {
      this.release();
    });
  }

  destroy(): void {
    this.stop();
  }

  private grab(node: NodeSingular): void {
    this.dragged = node;
    this.follow = this.reducedMotion.matches ? new Map() : followShares(node);
  }

  private release(): void {
    this.dragged = null;
    this.follow = new Map();
    if (this.reducedMotion.matches) {
      this.stop();
      this.cy.nodes().positions(node => ({ ...this.restOf(node) }));
      return;
    }
    this.start();
  }

  private start(): void {
    if (this.frame !== undefined) return;

    this.lastTime = undefined;
    this.frame = requestAnimationFrame(this.tick);
  }

  private stop(): void {
    if (this.frame !== undefined) cancelAnimationFrame(this.frame);
    this.frame = undefined;
  }

  private readonly tick = (time: number): void => {
    const elapsed = this.lastTime === undefined ? 1 / 60 : (time - this.lastTime) / 1000;
    this.lastTime = time;

    const frame = Math.min(elapsed, MAX_FRAME);
    const steps = Math.ceil(frame / MAX_STEP);
    let moving = false;
    this.cy.startBatch();
    for (let i = 0; i < steps; i++) moving = this.step(frame / steps);
    this.cy.endBatch();

    this.frame = moving || this.dragged ? requestAnimationFrame(this.tick) : undefined;
  };

  /** Advances all springs by `dt` seconds, returns whether any node moves. */
  private step(dt: number): boolean {
    const offset = this.dragOffset();
    let moving = false;

    this.cy.nodes().forEach((node) => {
      if (node === this.dragged) return;

      const share = this.follow.get(node.id()) ?? 0;
      const rest = this.restOf(node);
      const target = { x: rest.x + share * offset.x, y: rest.y + share * offset.y };
      const position = node.position();
      const velocity = this.velocity.get(node.id()) ?? { x: 0, y: 0 };

      velocity.x += (STIFFNESS * (target.x - position.x) - DAMPING * velocity.x) * dt;
      velocity.y += (STIFFNESS * (target.y - position.y) - DAMPING * velocity.y) * dt;
      const next = { x: position.x + velocity.x * dt, y: position.y + velocity.y * dt };

      if (Math.hypot(target.x - next.x, target.y - next.y) < REST_DISTANCE
        && Math.hypot(velocity.x, velocity.y) < REST_SPEED) {
        velocity.x = 0;
        velocity.y = 0;
        node.position({ ...target });
        return;
      }
      this.velocity.set(node.id(), velocity);
      node.position(next);
      moving = true;
    });

    return moving;
  }

  /** How far the dragged node has been moved away from its rest position. */
  private dragOffset(): Position {
    if (!this.dragged) return { x: 0, y: 0 };

    const rest = this.restOf(this.dragged);
    const position = this.dragged.position();
    return { x: position.x - rest.x, y: position.y - rest.y };
  }

  private restOf(node: NodeSingular): Position {
    return this.rest.get(node.id()) ?? node.position();
  }
}

/** Share of the drag each node follows, by its graph distance to `node`. */
function followShares(node: NodeSingular): Map<string, number> {
  const shares = new Map<string, number>([[node.id(), FOLLOW_BY_HOPS[0]]]);
  let frontier: NodeCollection = node;
  for (let hops = 1; hops < FOLLOW_BY_HOPS.length; hops++) {
    frontier = frontier.neighborhood().nodes().filter((n: NodeSingular) => !shares.has(n.id()));
    frontier.forEach((n: NodeSingular) => {
      shares.set(n.id(), FOLLOW_BY_HOPS[hops]);
    });
  }
  return shares;
}

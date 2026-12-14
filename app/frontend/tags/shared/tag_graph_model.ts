import type { SimulationLinkDatum, SimulationNodeDatum } from "d3-force";

/** Graph data as rendered by the server, see Tag.graph_data. */
export type GraphData = {
  nodes: { id: string; label: string }[];
  links: { source: string; target: string }[];
};

export type GraphNode = SimulationNodeDatum & {
  id: string;
  label: string;
  /** Distance to the focused tag in the visible graph. */
  distance: number;
  /** Space the node and its label take up, used to avoid overlaps. */
  radius: number;
  /** Where the layout last settled; the node springs back there. */
  home?: { x: number; y: number };
};

export type GraphLink = SimulationLinkDatum<GraphNode> & { id: string };

type Fold = { root: string; hidden: Set<string>; rootPosition: { x: number; y: number } };

/**
 * The part of the tag graph explored so far: the focused tag, all tags loaded
 * around the tags focused before, and the branches the user has folded away.
 *
 * Distances are measured from the focused tag within the visible graph.
 * Folding a link hides everything behind it, i.e. all tags that are further
 * away from the focused tag and reached via the link's outer end.
 */
export default class TagGraphModel {
  readonly nodes = new Map<string, GraphNode>();
  readonly links = new Map<string, GraphLink>();
  focusId?: string;
  private readonly folds = new Map<string, Fold>();
  private distances = new Map<string, number>();
  /** Neighbours within the visible graph. */
  private adjacency = new Map<string, Set<string>>();

  /**
   * Adds the tags and links not known yet. New tags start next to the tag
   * they were loaded for, such that they seem to grow out of it.
   */
  merge(data: GraphData, origin?: GraphNode): boolean {
    const added = data.nodes.filter(n => !this.nodes.has(n.id));
    added.forEach((n, i) => {
      // golden angle spiral, positions without origin are set by d3-force
      const angle = i * 2.39996;
      const offset = 10 + 3 * i;
      this.nodes.set(n.id, {
        ...n,
        distance: Infinity,
        radius: 0,
        x: origin?.x === undefined ? undefined : origin.x + offset * Math.cos(angle),
        y: origin?.y === undefined ? undefined : origin.y + offset * Math.sin(angle),
      });
    });

    let changed = added.length > 0;
    data.links.forEach(({ source, target }) => {
      const id = linkId(source, target);
      if (this.links.has(id) || !this.nodes.has(source) || !this.nodes.has(target)) return;

      this.links.set(id, { id, source, target });
      changed = true;
    });
    if (changed) this.measure();
    return changed;
  }

  /** Focuses the given tag; branches folded behind it are unfolded. */
  focus(id: string): void {
    this.focusId = id;
    [...this.folds].filter(([, fold]) => fold.root === id)
      .forEach(([linkId]) => {
        this.unfold(linkId);
      });
    this.measure();
  }

  visibleNodes(): GraphNode[] {
    const hidden = this.hiddenIds();
    return [...this.nodes.values()].filter(n => !hidden.has(n.id));
  }

  visibleLinks(): GraphLink[] {
    const hidden = this.hiddenIds();
    return [...this.links.values()]
      .filter(l => !hidden.has(endId(l.source)) && !hidden.has(endId(l.target)));
  }

  /** The tag and its neighbours in the visible graph. */
  neighbours(id: string): Set<string> {
    return new Set([id, ...(this.adjacency.get(id) ?? [])]);
  }

  isFolded(link: GraphLink): boolean {
    return this.folds.has(link.id);
  }

  /** Whether clicking the link folds or unfolds something. */
  isFoldable(link: GraphLink): boolean {
    return this.isFolded(link) || this.branchBehind(link).hidden.size > 0;
  }

  /** Number of tags folded away behind the given tag. */
  foldedCount(id: string): number {
    return [...this.folds.values()]
      .filter(fold => fold.root === id)
      .reduce((sum, fold) => sum + fold.hidden.size, 0);
  }

  /** The tag behind which the link folds the graph. */
  foldRoot(link: GraphLink): GraphNode | undefined {
    const root = this.folds.get(link.id)?.root ?? this.branchBehind(link).root;
    return root === undefined ? undefined : this.nodes.get(root);
  }

  toggleFold(link: GraphLink): void {
    if (this.folds.has(link.id)) {
      this.unfold(link.id);
    }
    else {
      const { root, hidden } = this.branchBehind(link);
      const rootNode = root === undefined ? undefined : this.nodes.get(root);
      if (!rootNode || hidden.size === 0) return;

      this.folds.set(link.id, {
        root: rootNode.id, hidden, rootPosition: { x: rootNode.x ?? 0, y: rootNode.y ?? 0 },
      });
    }
    this.measure();
  }

  /**
   * Unfolds a branch. Its tags reappear relative to where the root of the
   * fold is now, i.e. they move along with it.
   */
  private unfold(id: string): void {
    const fold = this.folds.get(id);
    if (!fold) return;

    this.folds.delete(id);
    const root = this.nodes.get(fold.root);
    const dx = (root?.x ?? 0) - fold.rootPosition.x;
    const dy = (root?.y ?? 0) - fold.rootPosition.y;
    fold.hidden.forEach((hiddenId) => {
      const node = this.nodes.get(hiddenId);
      if (!node) return;
      node.x = (node.x ?? 0) + dx;
      node.y = (node.y ?? 0) + dy;
    });
  }

  /**
   * The outer end of the link and the tags behind it: everything that is
   * reached from the outer end when moving away from the focused tag.
   */
  private branchBehind(link: GraphLink): { root?: string; hidden: Set<string> } {
    const [a, b] = [endId(link.source), endId(link.target)];
    const [da, db] = [this.distanceOf(a), this.distanceOf(b)];
    if (da === db || !Number.isFinite(Math.min(da, db))) return { hidden: new Set() };

    const root = da > db ? a : b;
    const hidden = new Set<string>();
    let frontier = [root];
    while (frontier.length > 0) {
      const next: string[] = [];
      frontier.forEach((id) => {
        this.neighbours(id).forEach((n) => {
          if (this.distanceOf(n) !== this.distanceOf(id) + 1 || hidden.has(n)) return;
          hidden.add(n);
          next.push(n);
        });
      });
      frontier = next;
    }
    return { root, hidden };
  }

  /** Breadth-first search from the focused tag through the visible graph. */
  private measure(): void {
    this.distances = new Map();
    this.adjacency = new Map(this.visibleNodes().map(n => [n.id, new Set<string>()]));
    this.visibleLinks().forEach((l) => {
      const [s, t] = [endId(l.source), endId(l.target)];
      this.adjacency.get(s)?.add(t);
      this.adjacency.get(t)?.add(s);
    });
    if (this.focusId === undefined) return;

    this.distances.set(this.focusId, 0);
    const queue = [this.focusId];
    for (let id = queue.shift(); id !== undefined; id = queue.shift()) {
      const distance = this.distanceOf(id) + 1;
      (this.adjacency.get(id) ?? []).forEach((n) => {
        if (this.distances.has(n)) return;
        this.distances.set(n, distance);
        queue.push(n);
      });
    }
    this.nodes.forEach((node) => {
      node.distance = this.distanceOf(node.id);
    });
  }

  private distanceOf(id: string): number {
    return this.distances.get(id) ?? Infinity;
  }

  private hiddenIds(): Set<string> {
    const hidden = new Set<string>();
    this.folds.forEach((fold) => {
      fold.hidden.forEach((id) => {
        hidden.add(id);
      });
    });
    return hidden;
  }
}

/** d3-force replaces the ids of a link's ends by the nodes. */
export function endId(end: string | number | GraphNode): string {
  return typeof end === "object" ? end.id : String(end);
}

function linkId(a: string, b: string): string {
  return [a, b].sort().join("-");
}

/** Splits a label into lines of roughly the given length. */
export function wrapLabel(label: string, maxLength = 22): string[] {
  const lines: string[] = [];
  label.split(/\s+/).forEach((word) => {
    const last = lines.length - 1;
    if (last >= 0 && lines[last].length + word.length < maxLength) {
      lines[last] += ` ${word}`;
    }
    else {
      lines.push(word);
    }
  });
  return lines;
}

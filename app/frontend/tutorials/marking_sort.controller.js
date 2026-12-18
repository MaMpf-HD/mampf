import { Controller } from "@hotwired/stimulus";

const LAST = Number.MAX_SAFE_INTEGER;

/**
 * Switches the marking table between its own order, group by group, and one
 * by last name across all groups - for tests written in the lecture, whose
 * sheets come back as one alphabetical pile.
 *
 * The rows carry their place by name in `data-name-rank`. Both orders are read
 * once, when the table arrives: a row a stream redraws later keeps its id but
 * not its place. The choice is kept per table, so a redrawn table comes back
 * the way it was left.
 */
export default class extends Controller {
  static targets = ["body", "toggle"];
  static values = { key: String };

  connect() {
    const rows = this.rows();
    this.groupOrder = new Map(rows.map((row, index) => [row.id, index]));
    this.nameOrder = new Map(rows.map(row => [row.id, Number.parseInt(row.dataset.nameRank, 10)]));
    this.apply(this.stored());
  }

  // The pages are cut anew from the first one, in the new order.
  toggle() {
    this.apply(!this.byName);
    this.store(this.byName);
    this.dispatch("sorted");
  }

  apply(byName) {
    this.byName = byName;
    const order = byName ? this.nameOrder : this.groupOrder;
    const place = row => (Number.isInteger(order.get(row.id)) ? order.get(row.id) : LAST);
    this.rows()
      .sort((a, b) => place(a) - place(b))
      .forEach(row => this.bodyTarget.appendChild(row));
    this.updateToggle();
  }

  updateToggle() {
    if (!this.hasToggleTarget) return;

    const toggle = this.toggleTarget;
    toggle.setAttribute("aria-pressed", String(this.byName));
    toggle.title = this.byName ? toggle.dataset.labelNames : toggle.dataset.labelGroups;
  }

  rows() {
    return Array.from(this.bodyTarget.children).filter(row => row.tagName === "TR");
  }

  stored() {
    try {
      return window.localStorage.getItem(this.keyValue) === "name";
    }
    catch {
      return false;
    }
  }

  store(byName) {
    try {
      window.localStorage.setItem(this.keyValue, byName ? "name" : "group");
    }
    catch {
      // Private windows may refuse storage; the order then lasts for the page.
    }
  }
}

import { Controller } from "@hotwired/stimulus";

const LAST = Number.MAX_SAFE_INTEGER;

/**
 * Switches the marking table between its own order, group by group, and one
 * by last name across all groups - for tests written in the lecture, whose
 * sheets come back as one alphabetical pile.
 *
 * A row names its people in `data-sort-users`; the table knows where each of
 * them stands by name. A team stands where its first member by name does.
 * The table's own order is read when it arrives, by the row's first person,
 * so a row the server draws anew - under another id after a paper hand-in,
 * or with another member - keeps its place. The choice is kept per table,
 * so a redrawn table comes back the way it was left.
 */
export default class extends Controller {
  static targets = ["body", "toggle"];
  static values = { key: String, ranks: Object };

  connect() {
    this.groupOrder = new Map(this.rows().map((row, index) => [this.firstUser(row), index]));
    this.beforeCache = () => this.arrange(false);
    document.addEventListener("turbo:before-cache", this.beforeCache);
    this.apply(this.stored());
  }

  disconnect() {
    document.removeEventListener("turbo:before-cache", this.beforeCache);
  }

  // The pages are cut anew from the first one, in the new order.
  toggle() {
    this.apply(!this.byName);
    this.store(this.byName);
    this.dispatch("sorted");
  }

  apply(byName) {
    this.byName = byName;
    this.arrange(byName);
    this.updateToggle();
  }

  // A page Turbo keeps for the back button is kept in the table's own order,
  // which is what the next visit reads as that order.
  arrange(byName) {
    const place = byName ? row => this.nameRank(row) : row => this.groupRank(row);
    this.rows()
      .sort((a, b) => place(a) - place(b))
      .forEach(row => this.bodyTarget.appendChild(row));
  }

  nameRank(row) {
    const ranks = this.users(row)
      .map(user => this.ranksValue[user])
      .filter(rank => Number.isInteger(rank));
    return ranks.length ? Math.min(...ranks) : LAST;
  }

  groupRank(row) {
    return this.groupOrder.get(this.firstUser(row)) ?? LAST;
  }

  users(row) {
    return (row.dataset.sortUsers || "").split(" ").filter(Boolean);
  }

  firstUser(row) {
    return this.users(row)[0];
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

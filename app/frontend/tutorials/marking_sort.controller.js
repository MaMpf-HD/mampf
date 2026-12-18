import { Controller } from "@hotwired/stimulus";

const LAST = Number.MAX_SAFE_INTEGER;

/**
 * Sorts the marking table by tutorial or by last name. Positions are looked up
 * by user id, because a Turbo Stream can replace a row by one with another id.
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

  // Turbo must cache the page sorted by tutorial, as connect() reads that order
  // from the rows.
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
      // Without storage the order is not remembered.
    }
  }
}

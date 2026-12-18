import { Controller } from "@hotwired/stimulus";

/**
 * Dropdown for quickly switching users in local development.
 */
export default class extends Controller {
  /**
   * Keeps the dropdown open when clicking on elements with the `data-keep-open`
   * attribute, e.g. the search field.
   */
  keepOpen(event) {
    if (event.clickEvent?.target.closest("[data-keep-open]")) {
      event.preventDefault();
    }
  }

  /**
   * Puts the cursor into the search field once the menu is visible.
   */
  focusSearch() {
    this.element
      .querySelector("[data-impersonate-list-target='search']")
      ?.focus();
  }
}

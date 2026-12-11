import { Controller } from "@hotwired/stimulus";

/**
 * The dropdown for switching the user, which only local environments show.
 * Filtering is handled by the nested impersonate-list controller.
 */
export default class extends Controller {
  /**
   * Puts the cursor into the search field when the dropdown opens. Bootstrap
   * shows the menu in the same click, and a field takes the focus only once it
   * is visible, hence the delay.
   */
  focusSearch() {
    const search = this.element
      .querySelector("[data-impersonate-list-target='search']");
    setTimeout(() => search?.focus(), 0);
  }
}

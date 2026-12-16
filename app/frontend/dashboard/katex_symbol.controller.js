import { Controller } from "@hotwired/stimulus";
import katex from "katex";

/**
 * Typesets the element's text content as a KaTeX formula.
 *
 * The global auto-render only runs on `turbo:load`, so it misses content
 * swapped in via Turbo Streams (e.g. when the dashboard term changes).
 */
export default class extends Controller {
  connect() {
    katex.render(this.element.textContent.trim(), this.element, {
      throwOnError: false,
    });
  }
}

import { Controller } from "@hotwired/stimulus";

const SHEET_STATES = ["peek", "half", "full"] as const;
type SheetState = typeof SHEET_STATES[number];

const MOBILE_QUERY = "(max-width: 991.98px)";
const DRAG_THRESHOLD = 4;

/**
 * Related media panel on the tag page.
 *
 * - Switches between the "Media" and "Sections" tabs.
 * - Filters the media list by medium sort via chips.
 * - On small screens, the panel is a bottom sheet with three snap heights
 *   (peek, half, full), defined in show.scss. Tap the handle to cycle, or
 *   drag it.
 */
export default class TagMediaPanelController extends Controller<HTMLElement> {
  static targets = ["tab", "tabPanel", "chip", "group", "handle"];
  static values = { sheet: { type: String, default: "half" } };

  declare readonly tabTargets: HTMLElement[];
  declare readonly tabPanelTargets: HTMLElement[];
  declare readonly chipTargets: HTMLElement[];
  declare readonly groupTargets: HTMLElement[];
  declare readonly handleTarget: HTMLElement;
  declare readonly hasHandleTarget: boolean;
  declare sheetValue: SheetState;

  private drag?: { startY: number; startHeight: number; moved: boolean };
  private suppressClick = false;

  selectTab(event: Event): void {
    const name = (event.currentTarget as HTMLElement).dataset.tab;
    this.tabTargets.forEach((tab) => {
      const selected = tab.dataset.tab === name;
      tab.setAttribute("aria-selected", String(selected));
      tab.tabIndex = selected ? 0 : -1;
    });
    this.tabPanelTargets.forEach((panel) => {
      panel.hidden = panel.dataset.tab !== name;
    });
    if (this.sheetValue === "peek") this.sheetValue = "half";
  }

  filterSort(event: Event): void {
    const chip = event.currentTarget as HTMLElement;
    const sort = chip.dataset.sort;
    this.chipTargets.forEach((c) => {
      c.setAttribute("aria-pressed", String(c === chip));
    });
    this.groupTargets.forEach((group) => {
      group.hidden = sort !== "all" && group.dataset.sort !== sort;
    });
    this.element.classList.toggle("is-filtered", sort !== "all");
  }

  toggleSheet(): void {
    if (this.suppressClick) {
      this.suppressClick = false;
      return;
    }
    const index = SHEET_STATES.indexOf(this.sheetValue);
    this.sheetValue = SHEET_STATES[(index + 1) % SHEET_STATES.length];
  }

  startDrag(event: PointerEvent): void {
    if (!window.matchMedia(MOBILE_QUERY).matches) return;

    this.suppressClick = false;
    this.drag = {
      startY: event.clientY,
      startHeight: this.element.getBoundingClientRect().height,
      moved: false,
    };
    this.handleTarget.setPointerCapture(event.pointerId);
  }

  moveDrag(event: PointerEvent): void {
    if (!this.drag) return;

    const delta = this.drag.startY - event.clientY;
    if (Math.abs(delta) > DRAG_THRESHOLD) this.drag.moved = true;
    if (!this.drag.moved) return;

    const height = Math.min(this.heightOf("full"),
      Math.max(this.heightOf("peek"), this.drag.startHeight + delta));
    this.element.classList.add("is-dragging");
    this.element.style.setProperty("--tag-sheet-drag-height", `${height}px`);
  }

  endDrag(): void {
    const drag = this.drag;
    this.drag = undefined;
    if (!drag?.moved) return;

    const height = this.element.getBoundingClientRect().height;
    this.element.classList.remove("is-dragging");
    this.element.style.removeProperty("--tag-sheet-drag-height");
    this.sheetValue = SHEET_STATES.reduce((best, state) =>
      Math.abs(this.heightOf(state) - height) < Math.abs(this.heightOf(best) - height)
        ? state
        : best);
    // the click event following the pointerup must not toggle the sheet again
    this.suppressClick = true;
  }

  sheetValueChanged(): void {
    this.element.dataset.sheet = this.sheetValue;
    if (this.hasHandleTarget) {
      this.handleTarget.setAttribute("aria-expanded", String(this.sheetValue !== "peek"));
    }
  }

  /** Height in pixels of the given state, see the --tag-sheet-* variables. */
  private heightOf(state: SheetState): number {
    const container = this.element.parentElement;
    if (!container) return 0;

    const value = getComputedStyle(container).getPropertyValue(`--tag-sheet-${state}`).trim();
    if (value.endsWith("%")) {
      return (parseFloat(value) / 100) * container.getBoundingClientRect().height;
    }
    return parseFloat(value);
  }
}

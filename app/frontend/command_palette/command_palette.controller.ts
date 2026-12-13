import { Controller } from "@hotwired/stimulus";
import { loadPaletteData, reloadUser } from "./data/palette_data";
import { buildIndex } from "./data/palette_index";
import { loadRecentIds, rememberRecentId } from "./data/recent_results";
import { rank } from "./matching/ranking";
import { isPinButton, submitPinToggle } from "./pinning";
import { ResultList } from "./result_list";
import type { PaletteIndex, PaletteResult, ResultGroup } from "./types";

declare global {
  interface Window {
    Turbo?: { visit(location: string): void };
  }
}

/** Elements in which Ctrl+K already means something (Trix: insert a link). */
const OWN_CTRL_K_SELECTOR = "trix-editor, .CodeMirror, .cm-editor";

/** On a Mac, ⌘+K opens the palette instead of Ctrl+K. */
const IS_MAC = /Mac|iPhone|iPad/.test(navigator.userAgent);

export default class extends Controller {
  static targets = [
    "dialog", "input", "listbox", "groupTemplate", "optionTemplate",
    "loading", "empty", "error", "status", "shortcut", "modifier",
  ];

  static values = {
    meUrl: String,
    catalogUrl: String,
    userId: Number,
    lectureId: Number,
    pinPath: String,
    unpinPath: String,
    pinLabel: String,
    unpinLabel: String,
    groupLabels: Object,
    resultCountOne: String,
    resultCountOther: String,
  };

  declare readonly dialogTarget: HTMLDialogElement;
  declare readonly inputTarget: HTMLInputElement;
  declare readonly listboxTarget: HTMLElement;
  declare readonly groupTemplateTarget: HTMLTemplateElement;
  declare readonly optionTemplateTarget: HTMLTemplateElement;
  declare readonly loadingTarget: HTMLElement;
  declare readonly emptyTarget: HTMLElement;
  declare readonly errorTarget: HTMLElement;
  declare readonly statusTarget: HTMLElement;
  declare readonly shortcutTargets: HTMLElement[];
  declare readonly modifierTargets: HTMLElement[];

  declare readonly meUrlValue: string;
  declare readonly catalogUrlValue: string;
  declare readonly userIdValue: number;
  declare readonly lectureIdValue: number;
  declare readonly hasLectureIdValue: boolean;
  declare readonly pinPathValue: string;
  declare readonly unpinPathValue: string;
  declare readonly pinLabelValue: string;
  declare readonly unpinLabelValue: string;
  declare readonly groupLabelsValue: Record<ResultGroup, string>;
  declare readonly resultCountOneValue: string;
  declare readonly resultCountOtherValue: string;

  private index: PaletteIndex | null = null;
  private resultList!: ResultList;
  private pointerDownOnBackdrop = false;
  private flashHome: { flash: HTMLElement; placeholder: Comment } | null = null;
  private readonly onShortcut = (event: KeyboardEvent): void => {
    this.handleShortcut(event);
  };

  private readonly onBeforeCache = (): void => {
    this.close();
  };

  connect(): void {
    this.resultList = new ResultList(this.listboxTarget, this.inputTarget,
      this.groupTemplateTarget, this.optionTemplateTarget, this.groupLabelsValue,
      { pin: this.pinLabelValue, unpin: this.unpinLabelValue });
    document.addEventListener("keydown", this.onShortcut);
    document.addEventListener("turbo:before-cache", this.onBeforeCache);
    this.showPlatformShortcut();
    if (this.hasLectureIdValue) {
      rememberRecentId(this.userIdValue, `lecture:${this.lectureIdValue}`);
    }
    this.preloadWhenIdle();
  }

  disconnect(): void {
    document.removeEventListener("keydown", this.onShortcut);
    document.removeEventListener("turbo:before-cache", this.onBeforeCache);
    this.lowerFlash();
  }

  open(): void {
    if (this.dialogTarget.open) {
      return;
    }
    this.inputTarget.value = "";
    this.dialogTarget.showModal();
    this.raiseFlash();
    this.inputTarget.focus();
    void this.refresh();
  }

  close(): void {
    if (this.dialogTarget.open) {
      this.dialogTarget.close();
    }
  }

  /**
   * The open dialog is in the browser's top layer, above everything else on
   * the page, including the flash messages. So while it is open, the flash
   * messages live inside of it.
   */
  private raiseFlash(): void {
    const flash = document.getElementById("flash-messages");
    if (!flash || this.flashHome) {
      return;
    }
    const placeholder = document.createComment("flash-messages");
    flash.replaceWith(placeholder);
    this.dialogTarget.append(flash);
    this.flashHome = { flash, placeholder };
  }

  /** Puts the flash messages back to their place when the dialog closes. */
  lowerFlash(): void {
    if (!this.flashHome) {
      return;
    }
    this.flashHome.placeholder.replaceWith(this.flashHome.flash);
    this.flashHome = null;
  }

  search(): void {
    this.render();
  }

  navigate(event: KeyboardEvent): void {
    if (event.isComposing) {
      return;
    }
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault();
      this.resultList.move(event.key === "ArrowDown" ? 1 : -1);
    }
    else if (event.key === "Enter") {
      event.preventDefault();
      const result = this.resultList.active;
      if (!result) {
        return;
      }
      if (event.shiftKey) {
        void this.togglePin(result);
      }
      else {
        this.choose(result, event.ctrlKey || event.metaKey);
      }
    }
  }

  pick(event: MouseEvent): void {
    const target = event.target as Element;
    const result = this.resultList.resultFor(target);
    if (!result) {
      return;
    }
    event.preventDefault();
    if (isPinButton(target)) {
      void this.togglePin(result);
    }
    else {
      this.choose(result, event.ctrlKey || event.metaKey);
    }
  }

  hover(event: MouseEvent): void {
    this.resultList.activateElement(event.target as Element);
  }

  /** A click on a heading or between the options would take the focus off the input. */
  keepFocus(event: MouseEvent): void {
    event.preventDefault();
  }

  notePointerDown(event: PointerEvent): void {
    this.pointerDownOnBackdrop = event.target === this.dialogTarget;
  }

  /**
   * Closes the dialog on a click on its backdrop (but not after a drag from
   * the input to the backdrop).
   */
  closeOnBackdrop(event: MouseEvent): void {
    if (event.target === this.dialogTarget && this.pointerDownOnBackdrop) {
      this.close();
    }
  }

  /**
   * <dialog> closes on Escape natively, but some embedded browsers (e.g. the
   * one in VS Code) only send the keydown to the page.
   */
  private handleShortcut(event: KeyboardEvent): void {
    if (event.isComposing || event.repeat) {
      return;
    }
    if (event.key === "Escape" && this.dialogTarget.open) {
      event.preventDefault();
      this.close();
      return;
    }

    const modifier = IS_MAC ? event.metaKey : event.ctrlKey;
    if (!modifier || event.altKey || event.shiftKey) {
      return;
    }
    const isK = event.key.toLowerCase() === "k" || event.code === "KeyK";
    if (!isK) {
      return;
    }
    const target = event.target as Element | null;
    if (target?.closest(OWN_CTRL_K_SELECTOR)) {
      return;
    }

    event.preventDefault();
    if (this.dialogTarget.open) {
      this.close();
    }
    else {
      this.open();
    }
  }

  /**
   * Rebuilds the index when the palette opens. The underlying data is cached,
   * but some things like "recently visited" and "pinned" change over time.
   * The user's data (roles, visible lectures) can change on the server without
   * the page noticing, so it is revalidated in the background while the cached
   * data is already shown.
   */
  private async refresh(keepActive = false): Promise<void> {
    this.errorTarget.hidden = true;
    if (!this.index) {
      this.loadingTarget.hidden = false;
    }
    try {
      const data = await loadPaletteData(this.urls);
      this.index = buildIndex(data, loadRecentIds(this.userIdValue));
    }
    catch (error) {
      console.error(error);
      this.errorTarget.hidden = false;
    }
    finally {
      this.loadingTarget.hidden = true;
    }
    this.render(keepActive);
    if (this.index) {
      await this.revalidate();
    }
  }

  /**
   * Swaps in freshly fetched user data, keeping the cached data on failure.
   * Data that was fetched recently is left alone unless `force` is set.
   */
  private async revalidate(force = false): Promise<void> {
    try {
      const data = await reloadUser(this.urls, force);
      if (!data) {
        return;
      }
      this.index = buildIndex(data, loadRecentIds(this.userIdValue));
      this.render(true);
    }
    catch (error) {
      console.warn("Failed to refresh command palette data.", error);
    }
  }

  private render(keepActive = false): void {
    if (!this.index) {
      return;
    }
    const query = this.inputTarget.value;
    this.resultList.render(rank(query, this.index), query, keepActive);
    const isEmpty = this.resultList.isEmpty;
    this.emptyTarget.hidden = !isEmpty || query.trim() === "";
    this.inputTarget.setAttribute("aria-expanded", String(!isEmpty));
    this.announce(query);
  }

  /** Tells screen readers how many results there are (or that there are none). */
  private announce(query: string): void {
    const count = this.resultList.count;
    if (count === 0) {
      this.statusTarget.textContent = query.trim() === ""
        ? ""
        : this.emptyTarget.textContent.trim();
    }
    else {
      this.statusTarget.textContent = count === 1
        ? this.resultCountOneValue
        : this.resultCountOtherValue.replace("{count}", String(count));
    }
  }

  private choose(result: PaletteResult, inNewTab: boolean): void {
    rememberRecentId(this.userIdValue, result.id);
    if (inNewTab) {
      window.open(result.path, "_blank", "noopener");
      return;
    }
    this.close();
    if (window.Turbo) {
      window.Turbo.visit(result.path);
    }
    else {
      window.location.assign(result.path);
    }
  }

  /** Pins or unpins the lecture of a result and keeps the palette open. */
  private async togglePin(result: PaletteResult): Promise<void> {
    if (!result.pin) {
      return;
    }
    const paths = { pin: this.pinPathValue, unpin: this.unpinPathValue };
    if (await submitPinToggle(result.pin, paths)) {
      await this.revalidate(true);
    }
  }

  private get urls(): { me: string; catalog: string } {
    return { me: this.meUrlValue, catalog: this.catalogUrlValue };
  }

  /** Fetches the data in the background, so that the first open is instant. */
  private preloadWhenIdle(): void {
    const preload = (): void => {
      loadPaletteData(this.urls).catch(() => {
        console.warn("Failed to preload command palette data. Will retry on next open.");
      });
    };
    if ("requestIdleCallback" in window) {
      window.requestIdleCallback(preload);
    }
    else {
      setTimeout(preload, 1000);
    }
  }

  private showPlatformShortcut(): void {
    if (!IS_MAC) {
      return;
    }
    for (const shortcut of this.shortcutTargets) {
      shortcut.textContent = "⌘ K";
    }
    for (const modifier of this.modifierTargets) {
      modifier.textContent = "⌘";
    }
  }
}

import { Controller } from "@hotwired/stimulus";
import { forgetData, loadPaletteData } from "./data/palette_data";
import { buildIndex } from "./data/palette_index";
import { loadRecent, rememberRecent } from "./data/recent_results";
import type { RecentEntry } from "./data/recent_results";
import { rank } from "./matching/ranking";
import { ResultList } from "./result_list";
import { parseResultId, SEARCH_PAGE_ID } from "./results";
import { TagSearch } from "./tag_search";
import type {
  GlobalItem, PaletteIndex, PaletteResult, ResultGroup, SearchPageItem,
} from "./types";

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
    "loading", "empty", "error", "shortcut", "modifier", "spinner",
  ];

  static values = {
    meUrl: String,
    catalogUrl: String,
    searchUrl: String,
    searchPage: Object,
    userId: Number,
    lectureId: Number,
    pinned: Boolean,
    pinAction: Object,
    unpinAction: Object,
    groupLabels: Object,
  };

  declare readonly dialogTarget: HTMLDialogElement;
  declare readonly inputTarget: HTMLInputElement;
  declare readonly listboxTarget: HTMLElement;
  declare readonly groupTemplateTarget: HTMLTemplateElement;
  declare readonly optionTemplateTarget: HTMLTemplateElement;
  declare readonly loadingTarget: HTMLElement;
  declare readonly emptyTarget: HTMLElement;
  declare readonly errorTarget: HTMLElement;
  declare readonly shortcutTargets: HTMLElement[];
  declare readonly modifierTargets: HTMLElement[];
  declare readonly spinnerTarget: HTMLElement;

  declare readonly meUrlValue: string;
  declare readonly catalogUrlValue: string;
  declare readonly searchUrlValue: string;
  declare readonly searchPageValue: SearchPageItem;
  declare readonly userIdValue: number;
  declare readonly lectureIdValue: number;
  declare readonly hasLectureIdValue: boolean;
  declare pinnedValue: boolean;
  declare readonly pinActionValue: GlobalItem;
  declare readonly unpinActionValue: GlobalItem;
  declare readonly hasPinActionValue: boolean;
  declare readonly groupLabelsValue: Record<ResultGroup, string>;

  private index: PaletteIndex | null = null;
  private resultList!: ResultList;
  private tagSearch!: TagSearch;
  private nothingFound = false;
  private pointerDownOnBackdrop = false;
  private readonly onShortcut = (event: KeyboardEvent): void => {
    this.handleShortcut(event);
  };

  private readonly onBeforeCache = (): void => {
    this.close();
  };

  connect(): void {
    this.resultList = new ResultList(this.listboxTarget, this.inputTarget,
      this.groupTemplateTarget, this.optionTemplateTarget, this.groupLabelsValue);
    this.tagSearch = new TagSearch(this.searchUrlValue, this.searchPageValue);
    document.addEventListener("keydown", this.onShortcut);
    document.addEventListener("turbo:before-cache", this.onBeforeCache);
    this.showPlatformShortcut();
    if (this.hasLectureIdValue) {
      rememberRecent(this.userIdValue, `lecture:${this.lectureIdValue}`);
    }
    this.preloadWhenIdle();
  }

  disconnect(): void {
    document.removeEventListener("keydown", this.onShortcut);
    document.removeEventListener("turbo:before-cache", this.onBeforeCache);
    this.stopRemoteSearch();
  }

  open(): void {
    if (this.dialogTarget.open) {
      return;
    }
    this.inputTarget.value = "";
    this.dialogTarget.showModal();
    this.inputTarget.focus();
    void this.refresh();
  }

  close(): void {
    this.stopRemoteSearch();
    if (this.dialogTarget.open) {
      this.dialogTarget.close();
    }
  }

  /** Shows the local results right away and asks the server once typing pauses. */
  search(): void {
    this.searchRemotely(this.render());
    this.updateEmptyMessage();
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
      if (result) {
        this.choose(result, event.ctrlKey || event.metaKey);
      }
    }
  }

  pick(event: MouseEvent): void {
    const result = this.resultList.resultFor(event.target as Element);
    if (result) {
      event.preventDefault();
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
    const isJ = event.key.toLowerCase() === "j" || event.code === "KeyJ";
    if (!isK && !isJ) {
      return;
    }
    const target = event.target as Element | null;
    if (isK && target?.closest(OWN_CTRL_K_SELECTOR)) {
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
   */
  private async refresh(): Promise<void> {
    this.errorTarget.hidden = true;
    if (!this.index) {
      this.loadingTarget.hidden = false;
    }
    try {
      const data = await loadPaletteData(this.urls);
      this.index = buildIndex(data, this.recent, this.actions);
    }
    catch (error) {
      console.error(error);
      this.errorTarget.hidden = false;
    }
    finally {
      this.loadingTarget.hidden = true;
    }
    this.search();
  }

  /**
   * Shows the local results for the query, followed by the tags the server
   * has found for it so far. Returns the local results.
   */
  private render(keepActive = false): PaletteResult[] {
    if (!this.index) {
      this.nothingFound = false;
      return [];
    }
    const query = this.inputTarget.value;
    const local = rank(query, this.index);

    const tags = this.tagSearch.results(query, local);
    this.resultList.render([...local, ...tags], query, keepActive);
    this.nothingFound = query.trim() !== "" && local.length === 0
      && tags.every(result => result.id === SEARCH_PAGE_ID);

    return local;
  }

  private updateEmptyMessage(): void {
    this.emptyTarget.hidden = !this.nothingFound || !this.spinnerTarget.hidden;
  }

  /**
   * Shows the spinner while TagSearch waits for the server, and the tags
   * once they come in for the query that is still typed.
   */
  private searchRemotely(local: PaletteResult[]): void {
    const query = this.inputTarget.value.trim();
    const pending = this.tagSearch.request(query, local, () => {
      this.spinnerTarget.hidden = true;
      if (this.dialogTarget.open && this.inputTarget.value.trim() === query) {
        this.render(true);
      }
      this.updateEmptyMessage();
    });
    this.spinnerTarget.hidden = !pending;
  }

  private stopRemoteSearch(): void {
    this.tagSearch.cancel();
    this.spinnerTarget.hidden = true;
  }

  private choose(result: PaletteResult, inNewTab: boolean): void {
    if (result.method !== "get") {
      this.close();
      this.submit(result);
      return;
    }

    this.remember(result);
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

  /**
   * Remembers a visited result as recent.
   *
   * Tags are not part of the index, so they are stored as they were shown.
   */
  private remember(result: PaletteResult): void {
    if (result.id === SEARCH_PAGE_ID) {
      return;
    }
    if (parseResultId(result.id).kind !== "tag") {
      rememberRecent(this.userIdValue, result.id);
      return;
    }
    const { label, path } = result;
    rememberRecent(this.userIdValue, result.id, { label, path, locale: this.locale });
  }

  private get recent(): RecentEntry[] {
    return loadRecent(this.userIdValue)
      .filter(entry => !entry.snapshot || entry.snapshot.locale === this.locale);
  }

  private get locale(): string {
    return document.documentElement.lang;
  }

  /**
   * Sends a non-GET result (pinning, unpinning) as a form, so that Turbo
   * handles the response like any other form submission.
   */
  private submit(result: PaletteResult): void {
    const form = document.createElement("form");
    form.method = "post";
    form.action = result.path;
    form.hidden = true;
    form.append(hiddenInput("_method", result.method));
    const token = document.querySelector<HTMLMetaElement>("meta[name=csrf-token]")?.content;
    if (token) {
      form.append(hiddenInput("authenticity_token", token));
    }

    const isPinToggle = result.id === `global:${this.pinActionValue.key}`
      || result.id === `global:${this.unpinActionValue.key}`;
    form.addEventListener("turbo:submit-end", (event) => {
      const detail = (event as CustomEvent<{ success: boolean }>).detail;
      if (isPinToggle && detail.success) {
        this.pinnedValue = !this.pinnedValue;
        forgetData(this.meUrlValue);
      }
      form.remove();
    });

    document.body.append(form);
    form.requestSubmit();
  }

  /** Commands that depend on the current page: (un)pinning its lecture. */
  private get actions(): GlobalItem[] {
    if (!this.hasPinActionValue) {
      return [];
    }
    return [this.pinnedValue ? this.unpinActionValue : this.pinActionValue];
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

function hiddenInput(name: string, value: string): HTMLInputElement {
  const input = document.createElement("input");
  input.type = "hidden";
  input.name = name;
  input.value = value;
  return input;
}

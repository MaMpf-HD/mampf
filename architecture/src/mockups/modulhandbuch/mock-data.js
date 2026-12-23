/* ===== Modulhandbuch mockups — mock data loader =====
 * Loads the JSON files from src/mock_data/modulhandbuch/ and adds the values
 * the screens derive from them (terms used, handbook counts, latest term, …).
 * Needs HTTP (e.g. `mdbook serve`); file:// blocks fetch().
 */
const MOCK_DATA_DIR = "../../mock_data/modulhandbuch/";
const MOCK_TODAY = "2026-11-21";
const MOCK_FILES = ["enums", "terms", "users", "handbook_series", "curriculum_modules",
  "module_editions", "handbooks", "sections", "section_entries", "latex_layouts"];

// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
async function loadMockData() {
  let raw;
  try {
    const parts = await Promise.all(MOCK_FILES.map(f =>
      fetch(`${MOCK_DATA_DIR}${f}.json`).then((r) => {
        if (!r.ok) throw new Error(`${f}.json: HTTP ${r.status}`);
        return r.json();
      })));
    raw = Object.fromEntries(MOCK_FILES.map((f, i) => [f, parts[i]]));
  }
  catch (e) {
    showMockDataError(e);
    throw e;
  }
  mockChanges().forEach(c => applyMockChange(raw, c));
  globalThis.MOCK_RAW = raw;
  setTimeout(mockAfterLoad);
  return (globalThis.MOCK_DATA = buildMockData(raw));
}

/* ===== Mock changes =====
 * Saves, adds and deletes are kept in sessionStorage as a list of changes and replayed on
 * every load, so all mockup pages show them until the tab is closed or "Reset mock data".
 * Nothing is written to the JSON files.
 */
const MOCK_CHANGES_KEY = "mhb-mock-changes";
const MOCK_FLASH_KEY = "mhb-mock-flash";

function mockChanges() {
  try {
    return JSON.parse(sessionStorage.getItem(MOCK_CHANGES_KEY)) || [];
  }
  catch {
    return [];
  }
}

/** Applies one change ({ op: set / add / del, table, id, fields }) to the raw tables. */
function applyMockChange(raw, c) {
  const rows = raw[c.table];
  if (!rows) return;
  if (c.op === "add") rows.push({ ...c.fields, id: c.id });
  const i = rows.findIndex(r => r.id === c.id);
  if (i < 0) return;
  if (c.op === "set") Object.assign(rows[i], c.fields);
  if (c.op === "del") rows.splice(i, 1);
}

function mockRecord(c) {
  const all = mockChanges();
  all.push(c);
  sessionStorage.setItem(MOCK_CHANGES_KEY, JSON.stringify(all));
  if (globalThis.MOCK_RAW) applyMockChange(MOCK_RAW, c);
}

/** Changed-by stamp of the logged-in user (History: four columns). */
function mockStamp() {
  const u = typeof currentUser === "function" ? currentUser() : null;
  return { updated_at: new Date().toISOString(), updated_by_id: u ? u.id : null };
}

/** Saves fields of one record; also stamps updated_at / updated_by_id where the table has them. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function mockSave(table, id, fields) {
  const row = MOCK_RAW[table].find(r => r.id === id);
  const stamp = row && "updated_at" in row ? mockStamp() : {};
  mockRecord({ op: "set", table, id, fields: { ...fields, ...stamp } });
}

/** Adds a record with the next free id; returns the id. */
function mockAdd(table, fields) {
  const id = Math.max(0, ...MOCK_RAW[table].map(r => r.id)) + 1;
  const s = mockStamp(), stamp = { created_at: s.updated_at, created_by_id: s.updated_by_id, ...s };
  mockRecord({ op: "add", table, id, fields: { ...stamp, ...fields } });
  return id;
}

/** Deletes a record and what hangs below it (handbook → sections → entries; edition → entries). */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function mockDelete(table, id) {
  if (table === "handbooks") MOCK_RAW.sections.filter(s => s.handbook_id === id).forEach(s => mockDelete("sections", s.id));
  if (table === "sections") MOCK_RAW.section_entries.filter(x => x.section_id === id).forEach(x => mockDelete("section_entries", x.id));
  if (table === "module_editions") MOCK_RAW.section_entries.filter(x => x.module_edition_id === id).forEach(x => mockDelete("section_entries", x.id));
  mockRecord({ op: "del", table, id });
}

const MOCK_NO_COPY = ["id", "created_at", "updated_at", "created_by_id", "updated_by_id"];
const mockCopyFields = r => Object.fromEntries(Object.entries(r).filter(([k]) => !MOCK_NO_COPY.includes(k)));

/** EditionCopier: the edition of the source's module in `termId`; copied (status kept) if missing. Returns its id. */
function mockCopyEdition(srcId, termId) {
  const src = MOCK_RAW.module_editions.find(e => e.id === srcId);
  const ex = MOCK_RAW.module_editions.find(e => e.curriculum_module_id === src.curriculum_module_id && e.term_id === termId);
  if (ex) return ex.id;
  return mockAdd("module_editions", { ...mockCopyFields(src), term_id: termId, cloned_from_id: src.id, source: "copied" });
}

/** A new, empty edition of a module (status created, source new). Returns its id. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function mockNewEdition(moduleId, termId, extra = {}) {
  const fields = Object.fromEntries(Object.keys(MOCK_RAW.module_editions[0]).map(k => [k, ""]));
  const m = MOCK_RAW.curriculum_modules.find(x => x.id === moduleId);
  const last = MOCK_RAW.module_editions.filter(e => e.curriculum_module_id === moduleId).pop();
  return mockAdd("module_editions", { ...mockCopyFields(fields), curriculum_module_id: moduleId, term_id: termId,
    teaching_language: "de", name: last ? last.name : m.code, status: "created", responsible_user_id: null, cloned_from_id: null,
    source: "new", ...extra });
}

/** CloneService: a copy of a handbook in `termId` with its sections and entries (issue_date kept). Returns the new id. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function mockCloneHandbook(srcId, termId) {
  const src = MOCK_RAW.handbooks.find(h => h.id === srcId);
  const id = mockAdd("handbooks", { ...mockCopyFields(src), term_id: termId, cloned_from_id: src.id });
  MOCK_RAW.sections.filter(s => s.handbook_id === srcId).forEach((s) => {
    const sid = mockAdd("sections", { ...mockCopyFields(s), handbook_id: id, cloned_from_id: s.id });
    MOCK_RAW.section_entries.filter(x => x.section_id === s.id).forEach(x =>
      mockAdd("section_entries", { section_id: sid, position: x.position, module_edition_id: mockCopyEdition(x.module_edition_id, termId) }));
  });
  return id;
}

const LATEX_SPECIAL = {
  "\\": "\\textbackslash{}", "{": "\\{", "}": "\\}", "%": "\\%", "$": "\\$", "#": "\\#",
  "&": "\\&", "_": "\\_", "~": "\\textasciitilde{}", "^": "\\textasciicircum{}",
};
/** Plain text as LaTeX text: escapes every special character in one pass (e.g. "100%" → "100\%"). */
function escapeLatex(s) {
  return String(s).replace(/[\\{}%$#&_~^]/g, c => LATEX_SPECIAL[c]);
}

/** An empty handbook (language from the series, default layout, one section). Returns the new id. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function mockNewHandbook(seriesId, termId) {
  const p = MOCK_RAW.handbook_series.find(x => x.id === seriesId);
  const layout = MOCK_RAW.latex_layouts.find(l => l.default) || MOCK_RAW.latex_layouts[0];
  const first = MOCK_RAW.enums.section_title[0];
  const id = mockAdd("handbooks", { handbook_series_id: seriesId, term_id: termId, language: p.default_language,
    latex_layout_id: layout ? layout.id : null, title: `Modulhandbuch ${p.name}`, issue_date: null,
    intro: `\\begin{titlepage}\n\\centering\n{\\Huge Modulhandbuch ${escapeLatex(p.name)}}\\\\[1em]\n`
      + `${p.default_language === "en" ? "As of DD.MM.YYYY" : "Stand: TT.MM.JJJJ"}\n\\end{titlepage}\n\n\\tableofcontents`,
    cloned_from_id: null });
  mockAdd("sections", { handbook_id: id, title: p.default_language === "en" ? first.label_en : first.label_de,
    heading_level: "section", intro: "", outro: "",
    position: 1, cloned_from_id: null, info: "" });
  return id;
}

/** Message shown by `toast` on the next page load (after a reload or a redirect). */
function mockFlash(msg) {
  sessionStorage.setItem(MOCK_FLASH_KEY, msg);
}
/** Reloads (or opens `url`) so the page is built again from the changed data; `msg` is toasted there. */
function mockReload(msg, url) {
  if (msg) mockFlash(msg);
  if (url) location.href = url;
  else location.reload();
}

function mockReset() {
  sessionStorage.removeItem(MOCK_CHANGES_KEY);
  mockReload("Mock data reset");
}

/** After load: pending toast; "Screens" menu gets the change count and "Reset mock data". */
function mockAfterLoad() {
  const msg = sessionStorage.getItem(MOCK_FLASH_KEY);
  if (msg) {
    sessionStorage.removeItem(MOCK_FLASH_KEY);
    if (typeof toast === "function") toast(msg);
  }
  const header = [...document.querySelectorAll(".dropdown-header")].find(h => h.textContent === "Mockup screens");
  if (!header || header.parentElement.querySelector(".mock-reset")) return;
  const n = mockChanges().length;
  header.parentElement.insertAdjacentHTML("beforeend", `<li><hr class="dropdown-divider"></li>
    <li><a class="dropdown-item mock-reset ${n ? "" : "disabled"}" href="#"><i class="bi bi-arrow-counterclockwise"></i>Reset mock data
    <span class="desc">${n ? plural(n, "change") + " in this tab" : "no changes"}</span></a></li>`);
  header.parentElement.querySelector(".mock-reset").onclick = (e) => {
    e.preventDefault();
    mockReset();
  };
}

function showMockDataError(e) {
  const div = document.createElement("div");
  div.className = "banner banner-muted m-3";
  div.innerHTML = '<i class="bi bi-exclamation-triangle"></i><span>Could not load mock data from '
    + `<code>${MOCK_DATA_DIR}</code> (${String(e.message || e)}). `
    + "Open the mockups through <code>mdbook serve</code>, not as a local file.</span>";
  (document.querySelector("main") || document.body).prepend(div);
}

function buildMockData(raw) {
  const byId = arr => Object.fromEntries(arr.map(x => [x.id, x]));
  const enumLabel = key => Object.fromEntries(raw.enums[key].map(v => [v.key, v.label_en]));

  /* Terms: chronological order key, short label */
  const terms = raw.terms.map(t => ({ ...t, order: t.year * 2 + (t.season === "WS" ? 1 : 0) }))
    .sort((a, b) => a.order - b.order);
  const term = byId(terms);

  const users = byId(raw.users);
  const sections = byId(raw.sections);
  const handbookSeries = byId(raw.handbook_series);

  /* Handbooks: term, program, number of module entries */
  const handbooks = raw.handbooks.map(h => ({
    ...h, term: term[h.term_id], program: handbookSeries[h.handbook_series_id],
    moduleCount: raw.section_entries.filter(se => sections[se.section_id].handbook_id === h.id).length,
  }));
  const handbook = byId(handbooks);

  /* LaTeX layouts: handbooks that use them; each handbook gets its layout */
  const layouts = raw.latex_layouts.map(l => ({
    ...l, createdBy: users[l.created_by_id] || null, updatedBy: users[l.updated_by_id] || null,
    handbooks: handbooks.filter(h => h.latex_layout_id === l.id),
  }));
  const layout = byId(layouts);
  handbooks.forEach((h) => {
    h.layout = layout[h.latex_layout_id] || null;
  });

  /* Module editions: module, users, derived source / changed, handbooks that list it */
  const curriculumModule = byId(raw.curriculum_modules);
  const editions = raw.module_editions.map(e => ({
    ...e,
    term: term[e.term_id],
    module: curriculumModule[e.curriculum_module_id],
    responsible: users[e.responsible_user_id] || null,
    createdBy: users[e.created_by_id] || null,
    updatedBy: users[e.updated_by_id] || null,
    changed: editionChanged(e),
    handbooks: raw.section_entries.filter(se => se.module_edition_id === e.id)
      .map(se => handbook[sections[se.section_id].handbook_id]),
  }));
  const edition = byId(editions);

  /* Curriculum modules: terms with a description (first, last, count) */
  const modules = raw.curriculum_modules.map((m) => {
    const eds = editions.filter(e => e.curriculum_module_id === m.id).sort((a, b) => a.term.order - b.term.order);
    const ts = eds.map(e => e.term);
    /* latestName: name of the newest description; displayName: the internal title, else latestName */
    const latestName = eds.length ? eds[eds.length - 1].name : "";
    return { ...m, editionCount: ts.length, first: ts[0] || null, last: ts[ts.length - 1] || null,
      latestName, displayName: m.title || latestName };
  });

  /* Study programs (series = program + PO): expired flag, PO text from info, handbooks, latest term */
  const programs = raw.handbook_series.map((p) => {
    const hbs = handbooks.filter(h => h.handbook_series_id === p.id)
      .sort((a, b) => b.term.order - a.term.order);
    return {
      ...p,
      expired: !!p.expires_on && p.expires_on <= MOCK_TODAY,
      po: poText(p.info),
      handbooks: hbs,
      handbookCount: hbs.length,
      latest: hbs[0] ? hbs[0].term : null,
      slug: p.short_name.toLowerCase().replace(/%/g, "").trim().replace(/\s+/g, "-"),
    };
  });

  return {
    raw, terms, term, users, editions, edition, handbooks, handbook, modules, programs,
    module: byId(modules), program: byId(programs), layouts, layout,
    subjectLabel: enumLabel("subject_area"),
    subjectAreas: [...raw.enums.subject_area].sort((a, b) => a.position - b.position),
    languageLabel: enumLabel("language"),
    teachingLanguageLabel: enumLabel("teaching_language"),
    teachingLanguages: raw.enums.teaching_language,
    editionSources: raw.enums.edition_source.values,
    sectionTitles: raw.enums.section_title,
  };
}

/** "Changed since creation" filter: saved after it was created (a status-only change counts too, ⚑). */
function editionChanged(e) {
  return !!e.updated_at && e.updated_at !== e.created_at;
}

/** The PO of a series, as far as `info` names it ("PO vom 26.03.2015", "neue PO (letzte Änderung vom …)"); '' if none. */
function poText(info) {
  const t = String(info || "");
  const m = t.match(/(?:alten |neuen )?PO(?: vom [\d.]+| \(letzte Änderung vom [\d.]+\)| Änderung vom [\d.]+)?/);
  return m ? m[0].replace(/^alten /, "alte ").replace(/^neuen /, "neue ") : "";
}

/** Teaching language → label language of a single module page: de → German, en / de_or_en → English. */
function labelLang(e) {
  return e.teaching_language === "de" ? "de" : "en";
}

/** ModuleEdition#ects_value: leading number of the free-text `ects` ("3 ÜK" → 3), null if none. For sorting. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function ectsValue(e) {
  const m = String(e.ects ?? "").match(/^\s*(\d+)/);
  return m ? +m[1] : null;
}

/** `ects` for a row: "8 ECTS" when it is a plain number, else as typed ("3 ÜK"); '–' when empty. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function ectsLabel(e) {
  const v = String(e.ects ?? "").trim();
  return !v ? "–" : /^\d+$/.test(v) ? `${v} ECTS` : v;
}

/** ModuleEdition#printed_abbreviation: `abbreviation` (old Kürzel), else the module code. */
function abbreviationText(e) {
  return e.abbreviation || e.module.code;
}

/**
 * Chapters printed by `Handbook#intro` (`\chapter{…}` in the LaTeX). LaTeX numbers the
 * Sections after them, as in the printed handbook (DaCS: intro has 1, 2 → first Section is 3).
 */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function introChapterCount(intro) {
  return (String(intro || "").match(/^\s*\\chapter\{/gm) || []).length;
}

/* ===== Module page (single module PDF, preview) ===== */

/** Printed labels per language: German as in the old PDF, English as in the DaCS handbook. */
const MODULE_PAGE_LABELS = {
  de: { lv: "LV-Nr.", name: "Name", abbr: "Kürzel", ects: "LP", duration: "Dauer", cycle: "Angebotsturnus",
    format: "Lehrform", workload: "Arbeitsaufwand", usability: "Verwendbarkeit", language: "Sprache",
    lecturers: "Lehrende", exam_scheme: "Prüfungsschema", learning_goals: "Lernziele", topics: "Lerninhalte",
    prerequisites: "Teilnahmevoraussetzungen", credit_award: "Vergabe der LP und Modulendnote",
    literature: "Nützliche Literatur", langs: { de: "Deutsch", en: "Englisch", de_or_en: "Deutsch oder Englisch" } },
  en: { lv: "LV-Nr.", name: "Name", abbr: "Abbreviation", ects: "CP", duration: "Duration", cycle: "Offered",
    format: "Format", workload: "Workload", usability: "Availability", language: "Language",
    lecturers: "Lecturer(s)", exam_scheme: "Examination scheme", learning_goals: "Learning objectives",
    topics: "Learning content", prerequisites: "Requirements for participation",
    credit_award: "Requirements for the assignment of credits and final grade", literature: "Useful literature",
    langs: { de: "German", en: "English", de_or_en: "German or English" } },
};

/** A stored LaTeX fragment as HTML, roughly: escapes undone, line breaks kept (old PDFs print "- " lines as typed). */
function texFragmentHtml(t) {
  const h = String(t ?? "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    .replace(/\\([%&_#$])/g, "$1").replace(/\\textbf\{(.+?)\}/g, "<b>$1</b>").replace(/\\emph\{(.+?)\}/g, "<i>$1</i>");
  return h.split("\n").join("<br>");
}

/**
 * The printed module page of one ModuleEdition (layout of the DaCS handbook). `lang` = label language,
 * default from the teaching language (single module PDF). Exam modalities are not printed, as in the old PDF (⚑).
 */
function modulePageHtml(e, lang) {
  const L = MODULE_PAGE_LABELS[lang || labelLang(e)];
  const cell = (label, value) => `<td><b>${label}</b><br>${value ? texFragmentHtml(value) : ""}</td>`;
  const row = (label, value) => `<tr><th>${label}</th><td colspan="2">${value ? texFragmentHtml(value) : ""}</td></tr>`;
  return `<h3 class="mp-title">${texFragmentHtml(e.name)}</h3>
  <table class="mp">
    <tr>${cell(L.lv, e.lv_number)}${cell(L.name, e.name)}${cell(L.abbr, abbreviationText(e))}</tr>
    <tr>${cell(L.ects, e.ects)}${cell(L.duration, e.duration)}${cell(L.cycle, e.cycle)}</tr>
    <tr>${cell(L.format, e.format)}${cell(L.workload, e.workload)}${cell(L.usability, e.usability)}</tr>
    <tr>${cell(L.language, L.langs[e.teaching_language] || e.teaching_language)}${cell(L.lecturers, e.lecturers)}${cell(L.exam_scheme, e.exam_scheme)}</tr>
    ${row(L.learning_goals, e.learning_goals)}${row(L.topics, e.topics)}${row(L.prerequisites, e.prerequisites)}
    ${row(L.credit_award, e.credit_award)}${row(L.literature, e.literature)}
  </table>`;
}

const MODULE_PAGE_CSS = `.mp-title { font: 600 14pt/1.3 "Latin Modern Sans", Helvetica, Arial, sans-serif; margin: 0 0 10px; }
.mp { width: 100%; border-collapse: collapse; font: 10.5pt/1.35 "Latin Modern Roman", "Times New Roman", serif; }
.mp td, .mp th { border: 1px solid #000; padding: 4px 6px; vertical-align: top; text-align: left; }
.mp th { width: 18%; font-weight: 700; }
.mp tr:nth-child(-n+4) td { width: 33%; }`;

/**
 * Quick export: one module page as a printable page (browser print → PDF). Stands in for the
 * single module PDF (Export E3); the real one is rendered by the LaTeX template.
 */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function exportModulePage(e, lang) {
  if (!e) return;
  const w = window.open("", "_blank");
  if (!w) {
    if (typeof toast === "function") toast("Allow pop-ups to export the module page");
    return;
  }
  const code = abbreviationText(e), term = e.term ? e.term.short : "";
  w.document.write(`<!DOCTYPE html><html><head><meta charset="utf-8"><title>${code} · ${term}</title>
    <style>@page { size: A4; margin: 20mm; } body { margin: 20mm; } @media print { body { margin: 0; } } ${MODULE_PAGE_CSS}</style>
    </head><body>${modulePageHtml(e, lang)}<script>window.onload = () => window.print();</script></body></html>`);
  w.document.close();
}

/** What a description status means for the PDFs (Review & Release), shown on hover. */
const STATUS_HINT = {
  created: "created: not verified yet. Only in the All PDF.",
  checked: "checked: verified, not public. In the All and Checked PDF; not in the Official PDF.",
  published: "published: verified and public. In all three PDFs (All, Checked, Official).",
};

/** Status pill of a description (ModuleEdition) with its meaning on hover. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function edPill(st, label) {
  return `<span title="${STATUS_HINT[st] || ""}">${pill(st, label)}</span>`;
}

/** What each handbook PDF contains (Export E1, E2): one PDF per status level. */
const PDF_MODES = {
  all: { label: "All", includes: ["created", "checked", "published"], desc: "every description, watermark", draft: true, suffix: "_all" },
  checked: { label: "Checked", includes: ["checked", "published"], desc: "checked + published, watermark", draft: true, suffix: "_checked" },
  official: { label: "Official", includes: ["published"], desc: "published only, the PDF that is issued", draft: false, suffix: "" },
};

/** Sections of a handbook from the mock data: [{ title, editions: [ModuleEdition] }]. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function handbookSections(h) {
  return MOCK_DATA.raw.sections.filter(s => s.handbook_id === h.id).sort((a, b) => a.position - b.position)
    .map(s => ({ title: s.title || "", editions: MOCK_DATA.raw.section_entries.filter(x => x.section_id === s.id)
      .sort((a, b) => a.position - b.position).map(x => MOCK_DATA.edition[x.module_edition_id]).filter(Boolean) }));
}

/** How many entries of a handbook go into the PDF of `mode`: { n, total }. */
function pdfCoverage(sections, mode) {
  const all = sections.flatMap(s => s.editions);
  return { n: all.filter(e => PDF_MODES[mode].includes.includes(e.status)).length, total: all.length };
}

/**
 * Quick export: a handbook PDF as a printable page. Stands in for Export E1 / E2; the real one is
 * rendered by the LaTeX template. All / Checked: the descriptions of that status level with a status
 * mark, empty sections kept, watermark. Official: `published` only, no marks; a section whose modules
 * are all left out is dropped, sections without modules (text only, chapter headings) are kept.
 */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function exportHandbookPdf(h, sections, mode) {
  const w = window.open("", "_blank");
  if (!w) {
    if (typeof toast === "function") toast("Allow pop-ups to export the handbook");
    return;
  }
  const M = PDF_MODES[mode], draft = M.draft, lang = h.language === "en" ? "en" : "de";
  const inPdf = e => M.includes.includes(e.status);
  const missing = sections.flatMap(s => s.editions).filter(e => !inPdf(e));
  const { n, total } = pdfCoverage(sections, mode);
  const body = sections.filter(s => draft || !s.editions.length || s.editions.some(inPdf)).map(s => `<h2>${esc(s.title)}</h2>`
    + (s.editions.length || !draft ? "" : '<p class="ph">No modules in this section.</p>')
    + s.editions.filter(inPdf).map(e =>
      `<div class="mod">${draft ? `<span class="mark mark-${e.status}">${e.status}</span>` : ""}${modulePageHtml(e, lang)}</div>`).join("")).join("");
  const note = missing.length
    ? `<div class="note">${esc(M.label)} PDF: ${n} of ${total} modules (${M.includes.map(x => `<b>${x}</b>`).join(" + ")}). Left out: ${missing.map(e => esc(abbreviationText(e))).join(", ")}.</div>`
    : `<div class="note">${esc(M.label)} PDF: all ${total} modules.</div>`;
  w.document.write(`<!DOCTYPE html><html><head><meta charset="utf-8"><title>${esc(M.label)} PDF · ${esc(h.program.name)} · ${esc(h.term.short)}</title>
    <style>@page { size: A4; margin: 20mm; } body { margin: 20mm; font: 10.5pt/1.35 "Latin Modern Roman", "Times New Roman", serif; }
    @media print { body { margin: 0; } .note { display: none; } } ${MODULE_PAGE_CSS}
    h1 { font: 600 20pt/1.2 "Latin Modern Sans", Helvetica, Arial, sans-serif; } h2 { font: 600 15pt/1.2 "Latin Modern Sans", Helvetica, Arial, sans-serif; margin: 28px 0 12px; }
    .mod { position: relative; margin-bottom: 24px; } .ph { border: 1px dashed #999; color: #666; padding: 6px 8px; font-style: italic; }
    .mark { position: absolute; right: 0; top: 0; font: 9pt sans-serif; padding: 1px 6px; border: 1px solid; border-radius: 3px; }
    .mark-created { color: #8a6d00; } .mark-checked { color: #2a5ca8; } .mark-published { color: #2f7a43; }
    .note { font: 10pt sans-serif; background: #fff8dc; border: 1px solid #e0c96a; padding: 8px 10px; margin-bottom: 16px; }
    .wm { position: fixed; top: 45%; left: 0; right: 0; text-align: center; transform: rotate(-30deg); font: 700 72pt sans-serif; color: rgba(200, 0, 0, .08); pointer-events: none; }</style>
    </head><body>${draft ? '<div class="wm">Entwurf / Draft</div>' : ""}${note}
    <h1>${esc(h.program.name)} · ${esc(h.term.short)}</h1>${body}</body></html>`);
  w.document.close();
}

/** File name of a handbook export (Export S1): MHB_<short_name>_<term>[_all|_checked].<ext>. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function exportFileName(h, mode, ext = "pdf") {
  return `MHB_${h.program.short_name.replace(/\s+/g, "_")}_${h.term.short.replace(/[\s/]+/g, "_")}${PDF_MODES[mode].suffix}.${ext}`;
}

/** Section title suggestions (enum in code) in a language; for a <datalist>. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function sectionTitleOptions(lang) {
  return MOCK_DATA.sectionTitles.map(t => `<option value="${esc(lang === "en" ? t.label_en : t.label_de)}">`).join("");
}

/** Query string parameter as number, or the fallback. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function paramId(name, fallback) {
  const v = new URLSearchParams(location.search).get(name);
  return v ? +v : fallback;
}

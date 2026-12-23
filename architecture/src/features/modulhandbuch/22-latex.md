# LaTeX: Old → New

* How the new system builds the handbook PDF
* Old records, old PDF assembly: [Old Handbook System](00b-old-handbook-overview.md#how-a-handbook-is-stored)
* Migration: [Migration → LaTeX](23-migration.md#latex)
* Export flows and screens: [Export](17-export.md)

## Principle

```admonish decision "Texts stay LaTeX; the export compiles"
* **Stored texts stay LaTeX fragments**, taken over as they are
* **The export puts them together and compiles**, as in the old system
* Staff keep full control over the title page and opening chapters
```

| Part | Lives in | Old |
|---|---|---|
| Everything before `\begin{document}` | `ModuleHandbook::LatexLayout`, picked per handbook | Latex Element Header |
| Title page, table of contents, opening chapters (Präambel, Studienverlaufspläne, …) | `Handbook#intro`, LaTeX as is | Latex Element Intro |
| Chapters / sections with modules | `Section`s: heading generated from `title` + `heading_level`, `intro` / `outro` as is | Gruppierung |
| Module pages | Template | Modul text fields in the old layout |
| `\end{document}` | Template | Latex Element Footer |

```admonish note "Words used here"
* **LaTeX layout**: everything before `\begin{document}` (old *Header*): document class, packages, settings
   * not called "preamble", to avoid a clash with:
* **Präambel**: the university's qualification-objectives text (DaCS 1.1); part of `Handbook#intro`
* **Intro**: `Handbook#intro` (old Latex Element Intro) or `Section#intro` (old Gruppierung Latex Intro); the context says which
```

## New Design

### Old → new

| Old | New | Stored as |
|---|---|---|
| Header | `ModuleHandbook::LatexLayout`, reusable; each `Handbook` picks one (`latex_layout_id`) | LaTeX |
| Intro (title page, TOC, Präambel, Studienverlaufspläne, opening chapters) | `Handbook#intro`, unchanged | LaTeX |
| Footer | Template (`\end{document}`) | – |
| Gruppierung Name DE / EN | `Section#title`, one text in the handbook's language | Plain text |
| `Überschrift in Tex als` | `Section#heading_level`; the template writes `\chapter{title}` / `\section{title}` | Enum |
| Gruppierung `Latex Intro` / `Latex Extro` | `Section#intro` / `#outro`, unchanged (a chapter heading inside an Extro stays, see [Migration](23-migration.md#latex)) | LaTeX |
| Gruppierung `Info` | `Section#info`: internal note, not printed | Plain text |
| Latex Element `Info` | Dropped: the LaTeX is visible in the editor | – |
| Module text fields | Same fields | LaTeX (mostly plain text, line breaks kept) |
| `Source: anzeigen` | Editor shows the LaTeX source; description edit has a **Preview** ([Description Editing](13-description-editing.md) D6), the handbook intro only Check render / PDF | – |
| LatexLayoutListe | Nothing (same data) | – |
| Output → Latex | Source download, see [Engine and source download](#engine-and-source-download) | – |

### Handbook fields

| Field | Used for | Printed? |
|---|---|---|
| `language` | Picks the label set of the module pages | – |
| `latex_layout_id` | The `LatexLayout` printed before `\begin{document}` | Yes |
| `intro` | Everything between `\begin{document}` and the first `Section`: title page, `\tableofcontents`, opening chapters | Yes, as typed |
| `title` | Management: lists, editor header, public page header | No |
| `issue_date` | Management: the "Fassung vom" date, shown in lists; set by hand, kept by cloning | No |

```admonish decision "Title page is content"
* **Title and date on the title page are content**: typed in `Handbook#intro`, as in the old system
   * `title` / `issue_date`: only for managing handbooks, not linked to the LaTeX
* Dropped: `subtitle`, `title_page_notes`, `Handbook#outro`
   * PO line and facts block: on the title page in `intro`
   * no text after the last module in the old system (DaCS ends with a module page)
```

### `ModuleHandbook::LatexLayout`

* A reusable style: everything before `\begin{document}`
* Staff make one, reuse it; each handbook picks one

| Name/Field | Type/Kind | Description |
|---|---|---|
| `name` | DB column, unique | "Standard", "Standard (English)", "MSc DaCS" |
| `source` | DB column (LaTeX) | `\documentclass` … `\begin{document}`, taken over as typed |
| `notes` | DB column, nullable | What is special about it |
| `default` | DB column (Boolean) | Exactly one; preselected for new handbooks. "Set as default" turns the previous one off |
| `created_at/by`, `updated_at/by` | DB columns | See [History](18-history.md) |
| `handbooks` | Association | Handbooks that use it |

* Managed in: master data ([Base Data](11-base-data.md))
* Language: **the source is never changed for language**
   * a layout may set it itself (e.g. `ngerman` in `\documentclass`); German and English layouts can coexist
   * Check render warns if a layout's language does not match `Handbook#language`
* Change: applies to every handbook using it, at its next export
   * to try without risk: **Duplicate** first
* Delete: only when no handbook uses it

### Section: chapters and sections with modules

| Kind | `title` | `heading_level` | `intro` | entries | DaCS example |
|---|---|---|---|---|---|
| Chapter with modules | ✓ | chapter | optional | ✓ | 3 Compulsory modules, 5 Interdisciplinary competencies |
| Chapter heading above sections | ✓ | chapter | optional | – | 4 Elective modules |
| Section with text only | ✓ | section | ✓ | – | 4.1 Module assignment (table), 4.4 Modules from MSc Physics |
| Section with modules | ✓ | section | optional | ✓ | 4.2 Modules from computer science |
| Text without heading | empty | – | ✓ | – | (rare) |

* Third level (4.3.1): `\subsection{…}` inside a `Section#intro`, not a record
* `outro`: text after the last module page of that section (old Latex Extro), e.g. `\newpage`

### Where it is printed

```latex
<Handbook#latex_layout.source>          % ends with \begin{document}
<Handbook#intro>                        % title page, \tableofcontents, opening chapters, as typed
% for each Section, by position:
\chapter{<title>}  or  \section{<title>}   % from heading_level; nothing if title is empty
<Section#intro>                           % text after the heading
<module page> <module page> …             % SectionEntries, by position
<Section#outro>                           % text after the last module page
% … next Section
\end{document}
```

### The printed result: Informatik MSc DaCS

* Source: *Module Handbook Master Data and Computer Science, version as of 15.07.2026* (84 pages, output of the old system)
* Shows: where each printed part lives in the new design
* Old source: inferred; the PDF does not say which record a text came from

| Pages | Printed | No. | Old source (inferred) | New |
|---|---|---|---|---|
| 1 | Title page | – | Intro | `Handbook#intro` |
| 2–3 | Contents | – | Intro (`\tableofcontents`) | `Handbook#intro` |
| 4–7 | Qualification objectives, profile, particularities (1.1 *Preamble*, 1.2–1.5, 1.5.1–1.5.3 as subsections) | 1 | Intro | `Handbook#intro` |
| 8 | Model study plan and mobility (2.1 CP table per year, 2.2) | 2 | Intro | `Handbook#intro` |
| 9–15 | Compulsory modules: intro text, then IMS, IMP, IAF, IMT, IMC | 3 | Gruppierung (chapter) + Latex Intro | Section, chapter |
| 16 | Elective modules: intro text | 4 | Gruppierung Latex Intro, or an Extro (?) | Section, chapter (text) |
| 16–17 | Module assignment to subject areas, Table 4.1 | 4.1 | as above | Section, section (text + table) |
| 18–75 | Modules from computer science: one line, then 33 module pages | 4.2 | Gruppierung (section) | Section, section |
| 76–78 | Modules from BSc/MSc Mathematics (4.3.1, 4.3.2 as subsections), MSc Physics, MSc Computer Engineering: text only | 4.3–4.5 | Latex Extro of 4.2, or Gruppierungen without modules (?) | Sections, section (text) |
| 79–84 | Interdisciplinary competencies: intro text, then MLat, IInd, IBil, IAus | 5 | Gruppierung (chapter) + Latex Intro | Section, chapter |
| – | nothing after the last module page | – | Footer = `\end{document}` | template |

**Title page**
* title ("Module Handbook / Master Course of Studies …")
* university and faculty (fixed)
* "Version as of 15.07.2026" (typed by hand)
* PO line ("corresponding to examination regulations of 22.07.2010 with changes …")
* facts block (form of study, period, credit points, places, fee)
* New: all content in `intro`; `title` "Modulhandbuch Informatik MSc DaCS" and `issue_date` 15.07.2026 are separate management fields

**Module page** (fixed layout)
* header box: LV‑Nr., Name, Abbreviation, CP, Duration, Offered, Format, Workload, Availability, Language, Lecturer(s), Examination scheme
* labelled rows: Learning objectives, Learning content, Requirements for participation, Requirements for credits and final grade, Useful literature
* labels in the handbook's language, text as typed (IT‑Sicherheit 2 / 3: German under English labels)
* empty fields still print their label
* `- ` lines are lists; line breaks are kept

**Observations**
* Präambel: a university‑wide text, printed as 1.1 after the TOC
* Chapters 1 and 2: pure text; only 3–5 hold modules
* Sections without modules exist (4.1, 4.3–4.5)
* Typed section numbers go stale: chapter 4 says "Section 2.3" twice for today's 4.2
* No handbook‑level closing text

### Numbering in the editor

* Goal: the editor shows the same numbers as the PDF
* How: count the `\chapter{…}` lines in `Handbook#intro` (not `\chapter*`, not lines starting with `%`), number the sections on from there
   * DaCS: two → first section **3**, then 4, 4.1 … 4.5, 5
* `\chapter*` or own commands: not counted → numbers can differ from the PDF; Check render compares and warns
* Numbers are never stored

### New handbooks

* Created empty: default `intro` from the template (title page with program name and date placeholder, `\tableofcontents`); edited like any other text
* Cloned: copies the source's `intro`

### LaTeX in stored texts

| Text | Typical content |
|---|---|
| `Handbook#intro` | `titlepage`, `\tableofcontents`, `\chapter{…}`, `\section{…}`, `\subsection{…}`, `itemize`, `tabular` (Studienverlaufspläne), `\label` |
| `Section#intro` / `#outro` | Paragraphs, `itemize`, `tabular`, `\subsection{…}`, `\newpage`, `\label` / `\ref` |
| Module text fields | Plain text with line breaks and `- ` lines (as in the old form), a little math (`$O(n \log n)$`), sometimes `\href` |

* Special characters: as in LaTeX (`100\%`, `IBa\_100`)
   * the editor can escape on paste; **Check render** finds the rest ([Export](17-export.md))
* Line breaks in module text fields: kept by the template
* **References**: `\ref{…}` / `\pageref{…}` to a `\label{…}`, never a typed number
   * labels work across `intro` and sections (one `.tex` file; old: `\pageref{Studverlplanoption1}` in a Gruppierung points into the Intro)
   * Check render reports references without a label
* **Web pages**: ⚑ not designed; depends on whether public pages are built ([Public Pages](19-public-pages.md))

### Headings

| Heading | Stored as | Printed |
|---|---|---|
| Title page, opening chapters | `Handbook#intro` | As typed |
| Chapter / section with modules | `Section#title` + `Section#heading_level` | Template writes `\chapter{title}` / `\section{title}` |
| Third level | `\subsection` in an `intro` | As typed |
| Labels on a module page (LV‑Nr., Learning objectives, …) | Template, one set per language | Handbook language (single module PDF: from `teaching_language`) |

* **Section titles**: plain text on the `Section`; numbers never stored
* **Suggestions from an enum in code** (not a DB column), e.g. `compulsory`, `elective`, `interdisciplinary`, …
   * each value has a German and an English title (MaMpf i18n `de` / `en`)
   * the title field offers them in the handbook's language; picking one fills `Section#title`; the Dean can still edit or type any title
   * `Section` stores **only the text**; no `kind` column (later maybe: [Future Extensions](09-future-extensions.md#section-grouping-by-kind))
   * a new suggestion = a code change (like `subject_area`)

### Engine and Source Download

* **Engine**: LaTeX, as before; stored fragments go into the template unchanged, nothing converted for the PDF
* **`.tex` source download** (Handbook editor → PDF ▾ → Source (.tex), filter All / Checked / Official)
   * a zip: `MHB_<short_name>_<term>[_all|_checked].tex` plus the template's class / style files; compiles on its own
   * it is what the export compiles → a manual fix can be copied back into the right field
   * manual fixes in the file stay outside the system; the next export starts from the stored texts
* **Typst `.typ` source download** (PDF ▾ → Source (.typ), same filter)
   * converted from the stored LaTeX (module fields, `Handbook#intro`, `Section` intro / outro), e.g. via Pandoc LaTeX → Typst
   * page layout: a fixed Typst template; `LatexLayout` has no Typst equivalent
   * hand‑made title pages / own commands may not convert cleanly → the export lists what could not be converted, never fails silently
   * staff compile / adjust it themselves; LaTeX stays the engine for the PDFs

## Template

* One template per output, in the code base (versioned, reviewed like code)

| Output | Uses |
|---|---|
| Handbook (All / Checked / Official) | `Handbook#latex_layout`, `Handbook#intro`, per `Section` heading + intro + modules + outro, `\end{document}` |
| Single module | Default `LatexLayout`, one module page (labels from `teaching_language`) |
| New handbook | Default `intro` (title page, `\tableofcontents`) |

**Printed module fields** (as in the DaCS handbook, version 15.07.2026; label EN / DE → field)

| Part | Label | Field |
|---|---|---|
| Header box | LV‑Nr. | `lv_number` |
| | Name | `name` |
| | Abbreviation / Kürzel | `printed_abbreviation` |
| | CP / LP | `ects` |
| | Duration / Dauer | `duration` |
| | Offered / Angebotsturnus | `cycle` |
| | Format | `format` |
| | Workload / Arbeitsaufwand | `workload` |
| | Availability / Verwendbarkeit | `usability` |
| | Language / Sprache | `teaching_language` ("Deutsch / German", "Englisch / English", "Deutsch oder Englisch / German or English") |
| | Lecturer(s) / Lehrende | `lecturers` |
| | Examination scheme / Prüfungsschema | `exam_scheme` |
| Rows | Learning objectives / Lernziele | `learning_goals` |
| | Learning content / Lerninhalte | `topics` |
| | Requirements for participation / Teilnahmevoraussetzungen | `prerequisites` |
| | Requirements for the assignment of credits and final grade / Vergabe der LP und Modulendnote | `credit_award` |
| | Useful literature / Nützliche Literatur | `literature` |

* Not printed: `exam_modalities` (⚑, [Module Editions](03-module-editions.md)), `responsible_user_id`, `internal_remarks`, `status`

* Where to change what:
   * module page layout, label sets: template → a code change, all handbooks
   * packages, settings: a `LatexLayout` → every handbook using it
   * title page, opening chapters: per handbook, in `intro`

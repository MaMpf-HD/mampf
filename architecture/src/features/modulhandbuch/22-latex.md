# LaTeX: Old → New

How the new system builds the handbook PDF. The old system (records, how its PDF is assembled, the printed DaCS handbook): see [Old System: LaTeX Structure](00d-old-latex-structure.md). Migration: see [LaTeX Migration](23-latex-migration.md). Export flows and screens: see [Export](17-export.md).

---

## Principle

**Stored texts stay LaTeX fragments, taken over as they are; the export puts them together and compiles**, as in the old system. Staff keep full control over the title page and the opening chapters, as before.

| Part | Lives in | Old |
|---|---|---|
| Everything before `\begin{document}` | `Handbook::LatexLayout`, picked per handbook | Latex Element Header |
| Title page, table of contents, opening chapters (Präambel, Studienverlaufspläne, …) | `Handbook#intro`, LaTeX as is | Latex Element Intro |
| Chapters / sections with modules | `Section`s: heading generated from `title` + `heading_level`, `intro` / `outro` as is | Gruppierung |
| Module pages | Template | Modul text fields in the old layout |
| `\end{document}` | Template | Latex Element Footer |

```admonish note "Words used here"
- **LaTeX layout**: everything before `\begin{document}` (old *Header*): document class, packages, settings. Not called "preamble" here, to avoid a clash with:
- **Präambel**: the university's qualification-objectives text (DaCS 1.1). It is part of `Handbook#intro`.
- **Intro**: `Handbook#intro` (old Latex Element Intro) or `Section#intro` (old Gruppierung Latex Intro); the context says which.
```

---

## New Design

### Old → new

| Old | New | Stored as |
|---|---|---|
| Header | `Handbook::LatexLayout`, reusable; each `Handbook` picks one (`latex_layout_id`) | LaTeX |
| Intro (title page, TOC, Präambel, Studienverlaufspläne, opening chapters) | `Handbook#intro`, unchanged | LaTeX |
| Footer | Template (`\end{document}`) | – |
| Gruppierung Name DE / EN | `Section#title`, one text in the handbook's language | Plain text |
| `Überschrift in Tex als` | `Section#heading_level`; the template writes `\chapter{title}` / `\section{title}` | Enum |
| Gruppierung `Latex Intro` / `Latex Extro` | `Section#intro` / `#outro`, unchanged (a chapter heading inside an Extro stays, see [Migration](23-latex-migration.md)) | LaTeX |
| Gruppierung `Info` | `Section#info`: internal note, not printed | Plain text |
| Latex Element `Info` | Dropped: the LaTeX is visible in the editor | – |
| Module text fields | Same fields | LaTeX (mostly plain text, line breaks kept) |
| `Source: anzeigen` | Editor shows the LaTeX source plus a preview | – |
| LatexLayoutListe | Nothing (same data) | – |
| Output → Latex | Source download, see [Engine and source download](#engine-and-source-download) | – |

### Handbook fields

| Field | Used for | Printed? |
|---|---|---|
| `language` | Picks the label set of the module pages | – |
| `latex_layout_id` | The `LatexLayout` printed before `\begin{document}` | Yes |
| `intro` | Everything between `\begin{document}` and the first `Section`: title page, `\tableofcontents`, opening chapters | Yes, as typed |
| `title` | Management: lists, editor header, public page header | No |
| `issue_date` | Management: "version as of", shown in lists; set when publishing (default today), cleared by cloning | No |

- **Title and date on the title page are content**: typed in `Handbook#intro`, as in the old system. `title` / `issue_date` only serve to manage handbooks; they are not linked to the LaTeX.
- Dropped: `subtitle`, `title_page_notes`, `Handbook#outro`. The PO line and the facts block are on the title page in `intro`; the old system has no text after the last module (DaCS ends with a module page).

### `Handbook::LatexLayout`

A reusable style: everything before `\begin{document}`. Staff make one, reuse it, and each handbook picks one.

| Name/Field | Type/Kind | Description |
|---|---|---|
| `name` | DB column, unique | "Standard", "Standard (English)", "MSc DaCS" |
| `source` | DB column (LaTeX) | `\documentclass` … `\begin{document}`, taken over as typed |
| `notes` | DB column, nullable | What is special about it |
| `default` | DB column (Boolean) | Exactly one; preselected for new handbooks. "Set as default" turns the previous one off |
| `created_at/by`, `updated_at/by` | DB columns | See [History](18-history.md) |
| `handbooks` | Association | Handbooks that use it |

- Managed by the Dean of Studies in master data (see [Base Data](11-base-data.md)).
- **The source is never changed for language.** A layout may set the language itself (e.g. `ngerman` in `\documentclass`); a German and an English layout can coexist. Check render warns if a layout's language does not match `Handbook#language`.
- A change applies to every handbook using the layout at its next export. To try something without risk: **Duplicate** the layout first.
- Delete only when no handbook uses it.

### Section: chapters and sections with modules

| Kind | `title` | `heading_level` | `intro` | entries | DaCS example |
|---|---|---|---|---|---|
| Chapter with modules | ✓ | chapter | optional | ✓ | 3 Compulsory modules, 5 Interdisciplinary competencies |
| Chapter heading above sections | ✓ | chapter | optional | – | 4 Elective modules |
| Section with text only | ✓ | section | ✓ | – | 4.1 Module assignment (table), 4.4 Modules from MSc Physics |
| Section with modules | ✓ | section | optional | ✓ | 4.2 Modules from computer science |
| Text without heading | empty | – | ✓ | – | (rare) |

- A third level (4.3.1) is `\subsection{…}` inside a `Section#intro`, not a record.
- `outro` is text after the last module page of that section (old Latex Extro), e.g. `\newpage`.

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

### Worked example: Informatik MSc DaCS

| Printed | Number | Stored in |
|---|---|---|
| Title page, Contents | – | `Handbook#intro` |
| Qualification objectives, profile, … (1.1–1.5.3) | 1 | `Handbook#intro` |
| Model study plan and mobility (2.1, 2.2) | 2 | `Handbook#intro` |
| Compulsory modules + IMS, IMP, IAF, IMT, IMC | 3 | Section, chapter |
| Elective modules | 4 | Section, chapter (text) |
| Module assignment to subject areas | 4.1 | Section, section (text + Table 4.1) |
| Modules from computer science + 33 modules | 4.2 | Section, section |
| Modules from BSc/MSc Mathematics (4.3.1, 4.3.2 as `\subsection`) | 4.3 | Section, section (text) |
| Modules from MSc Physics | 4.4 | Section, section (text) |
| Modules from the MSc Computer Engineering | 4.5 | Section, section (text) |
| Interdisciplinary competencies + MLat, IInd, IBil, IAus | 5 | Section, chapter |

`title` "Modulhandbuch Informatik MSc DaCS" and `issue_date` 15.07.2026 are management fields. The printed title page, with its own typed date, is in `intro`.

### Numbering in the editor

The editor shows the same numbers as the PDF. It counts the `\chapter{…}` lines in `Handbook#intro` (not `\chapter*`, not lines starting with `%`) and numbers the `Section`s on from there: DaCS has two, so the first `Section` is **3**, then 4, 4.1 … 4.5, 5.

- Chapters made with `\chapter*` or own commands are not counted; then the editor's numbers can differ from the PDF. Check render compares them and warns.
- Numbers are never stored.

### New handbooks

A handbook created empty gets a default `intro` from the template: a title page (program name, date placeholder) and `\tableofcontents`. Staff edit it like any other text. A cloned handbook copies the source's `intro`.

### LaTeX in stored texts

| Text | Typical content |
|---|---|
| `Handbook#intro` | `titlepage`, `\tableofcontents`, `\chapter{…}`, `\section{…}`, `\subsection{…}`, `itemize`, `tabular` (Studienverlaufspläne), `\label` |
| `Section#intro` / `#outro` | Paragraphs, `itemize`, `tabular`, `\subsection{…}`, `\newpage`, `\label` / `\ref` |
| Module text fields | Plain text with line breaks and `- ` lines (as in the old form), a little math (`$O(n \log n)$`), sometimes `\href` |

- Special characters are written as in LaTeX (`100\%`, `IBa\_100`). The editor can escape on paste; **Check render** finds the rest (see [Export](17-export.md)).
- Line breaks in module text fields are kept by the template.
- **References**: write `\ref{…}` / `\pageref{…}` to a `\label{…}`, never a typed number (DaCS still says "Section 2.3" for today's 4.2). Labels work across `intro` and sections, since the export is one `.tex` file (old: `\pageref{Studverlplanoption1}` in a Gruppierung points into the Intro). Check render reports references without a label.
- **Web pages** (public handbook, preview) convert the same LaTeX to HTML (e.g. Pandoc, math with MathJax / KaTeX). The title page and `\tableofcontents` in `intro` are skipped; the page header shows `title` and the study program instead. Commands Pandoc does not know are shown as text; Check render warns about them.

### Headings

| Heading | Stored as | Printed |
|---|---|---|
| Title page, opening chapters | `Handbook#intro` | As typed |
| Chapter / section with modules | `Section#title` + `Section#heading_level` | Template writes `\chapter{title}` / `\section{title}` |
| Third level | `\subsection` in an `intro` | As typed |
| Labels on a module page (LV‑Nr., Learning objectives, …) | Template, one set per language | Handbook language (single module PDF: module's language) |

**Section titles are plain text on the `Section`.** The frontend offers suggestions; the chosen or typed text is saved in `Section#title`. Numbers are never stored.

- Suggestions come from `Handbook::HeadingSuggestion` (`name_de`, `name_en`, `heading_level`). Picking one copies the name in the handbook's language into `Section#title` and sets `heading_level`.
- No link from `Section` to the suggestion: editing a suggestion never changes existing handbooks.

```admonish warning "⚑ Open: is HeadingSuggestion needed?"
Simpler: suggest the distinct `Section#title`s already used in handbooks of the same language. No new table and no admin screen; the list fills itself. Decide before building.
```

### Engine and Source Download

**Engine: LaTeX**, as before. The stored fragments go into the template unchanged; nothing is converted for the PDF.

**Source download** (Handbook editor → Draft PDF ▾ → Source, draft or official filter):

- A zip: `MHB_<short_name>_<term>[_draft].tex` plus the template's class / style files; compiles on its own.
- It is what the export compiles, so a manual fix can be copied back into the right field.
- Manual fixes in the downloaded file stay outside the system; the next export starts again from the stored texts.

---

## Template

One template per output, in the code base (versioned, reviewed like code):

| Output | Uses |
|---|---|
| Handbook (draft / official) | `Handbook#latex_layout`, `Handbook#intro`, per `Section` heading + intro + modules + outro, `\end{document}` |
| Single module | Default `LatexLayout`, one module page (labels in the module's language) |
| New handbook | Default `intro` (title page, `\tableofcontents`) |

- Module page layout and label sets are in the template.
- Module page layout: a code change for all handbooks. Packages and settings: an edit of a `LatexLayout` (affects every handbook using it). Title page and opening chapters: edited per handbook in `intro`.

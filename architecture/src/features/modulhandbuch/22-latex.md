# LaTeX: Old → New

How the old system builds the handbook PDF from raw LaTeX, and how the new one does it. Export flows and screens: see [Export](17-export.md).

---

## Old Design

The PDF is raw LaTeX, concatenated in this order:

```
Header      Latex Element, per Modulhandbuch + Semester   \documentclass … \begin{document}
Intro       Latex Element, per Modulhandbuch + Semester   title page, Präambel, TOC,
                                                          Studienverlaufspläne, \chapter{Pflichtbereich}
for each Gruppierung (ordered by the "01 …" prefix in Kurz):
  heading   Name DE / EN, printed as "Überschrift in Tex als"
  Latex Intro                                             text, sometimes \chapter{Wahlbereich}
  for each Modul: module page                             fields, may contain \newpage, tabular, \href
  Latex Extro                                             \newpage, or the next chapter
Footer      Latex Element                                 \end{document}
```

| Where | Field | Content |
|---|---|---|
| Latex Element `Header` | `Latex Source` | Document class, packages, settings. Differs between handbooks only by language (`ngerman` / English). Copied every semester for all 16 handbooks |
| Latex Element `Intro` | `Latex Source` | Title page with a hand‑edited date ("Achtung: Das Datum muss noch aktualisiert werden!"), Präambel, TOC, Studienverlaufspläne, the first chapter heading |
| Latex Element `Footer` | `Latex Source` | Only `\end{document}` |
| Latex Element, Gruppierung | `Info` | Describes what the hidden LaTeX contains, because the list does not show it |
| Gruppierung | `Latex Intro`, `Latex Extro` | Text around the modules, `\newpage`, chapter headings of the following sections |
| Gruppierung | `Überschrift in Tex als` | Heading level (e.g. Section) |
| Modul | all text fields | Mostly plain text; some `\newpage`, `tabular`, `\href`, `\pageref`, a little math |

- `Source: anzeigen / nicht anzeigen` shows the raw LaTeX in the list.
- LatexLayoutListe shows the same records and the same edit form as LatexElementeListe (record [788] in both): a second menu entry, not a second model.

---

## New Design

**Like the old system: stored texts are LaTeX fragments, the export puts them together and compiles.** What changes: the copies (Header, Footer) move into one template, the title page gets its own fields, and chapters become records.

| Old | New | Stored as |
|---|---|---|
| Header | Built‑in preamble in the template, one per language (`de`, `en`), picked by `Handbook#language`; `Handbook#latex_header` replaces it for one handbook | LaTeX, optional |
| Footer | Template (`\end{document}`) | – |
| Intro: title page | `Handbook#title`, `#subtitle`, `#issue_date`; the template renders the title page | Plain text, date |
| Intro: TOC | Template (`\tableofcontents`) | – |
| Intro: Präambel, profile, Studienverlaufspläne | `Handbook#intro` | LaTeX |
| Chapter heading at the end of Intro or in a Latex Extro | Own `Section` with `heading_level: chapter` (see [Handbooks](04-handbooks.md)) | – |
| Gruppierung Name DE / EN | `Section#title`, one text in the handbook's language; suggestions, see [Headings](#headings) | Plain text |
| `Überschrift in Tex als` | `Section#heading_level`; the template writes `\chapter{title}` / `\section{title}` | Enum |
| Gruppierung `Latex Intro` / `Latex Extro` | `Section#intro` / `#outro` (`\newpage` allowed, as before) | LaTeX |
| Gruppierung `Info` | `Section#info`: internal note, not printed | Plain text |
| Latex Element `Info` | Dropped: Header / Footer are in the template, the intro is shown in the editor | – |
| Module text fields | Same fields | LaTeX (mostly plain text, line breaks kept) |
| `Source: anzeigen` | Editor shows the LaTeX source plus a preview | – |
| LatexLayoutListe | Nothing (same data) | – |
| Output → Latex | Source download, see [Engine and source download](#engine-and-source-download) | – |

```admonish note "Why the title page is not LaTeX"
The one place where we do not keep the old LaTeX: the title page in the old Intro. Its date was edited by hand every semester ("Achtung: Das Datum muss noch aktualisiert werden!"). As fields, `issue_date` can be required before publishing, and cloning clears it. The import cuts the title page out of the old Intro once; the rest of the Intro is kept as LaTeX.
```

### Intro and Outro: Where They Are Printed

Intro and outro are LaTeX fragments the template drops in **before** and **after** something it generates itself. They never contain `\documentclass`, `\begin{document}` or the heading of their own section.

```latex
<Handbook#latex_header, or built-in preamble de/en>   % ends with \begin{document}
<title page from title, subtitle, issue_date>
\tableofcontents
<Handbook#intro>          % front matter: \chapter{Qualification objectives …}, \chapter{Model study plan …}
\chapter{Compulsory modules}        % from Section#title + heading_level
<Section#intro>           % text after the heading, before the first module page
<module page IMS> <module page IMP> …
<Section#outro>           % text after the last module page, before the next heading (e.g. \newpage)
\chapter{Elective modules}
<Section#intro>
\section{Module assignment to subject areas}
<Section#intro>           % a text-only section: intro, no modules
…
<Handbook#outro>          % after the last section (e.g. contact, notes)
\end{document}
```

| Field | Printed | Old field |
|---|---|---|
| `Handbook#intro` | After title page and TOC, before the first section | Latex Element Intro (without title page and TOC) |
| `Handbook#outro` | After the last section, before `\end{document}` | – (old: end of the last Latex Extro, or Footer) |
| `Section#intro` | Right after the section's heading, before its first module page | Gruppierung Latex Intro |
| `Section#outro` | After the section's last module page, before the next heading | Gruppierung Latex Extro |

### LaTeX in Stored Texts

| Text | Typical content |
|---|---|
| `Handbook#intro` / `#outro` | `\chapter{…}`, `\section{…}`, `\subsection{…}`, `itemize`, `tabular` (Studienverlaufspläne are plain text tables) |
| `Section#intro` / `#outro` | Paragraphs, `itemize`, `tabular`, `\subsection{…}` (DaCS 4.3.1), `\newpage` |
| Module text fields | Plain text with line breaks and `- ` lines (as in the old form), a little math (`$O(n \log n)$`), sometimes `\href` |

- Special characters are written as in LaTeX (`100\%`, `IBa\_100`). The editor can escape on paste; **Check render** finds the rest (see [Export](17-export.md)).
- Line breaks in module text fields are kept by the template (old PDFs print `- ` lines as typed).
- **Numbering** is LaTeX's: `\chapter` in `Handbook#intro` counts, so the first `Section` of DaCS prints as "3". The editor shows the same numbers by counting the intro's `\chapter` lines.
- **Web pages** (public handbook, preview) convert the same LaTeX to HTML (e.g. Pandoc, math with MathJax / KaTeX). Commands it does not know are shown as text; Check render warns about them.

### Headings

Where each heading comes from:

| Heading | Stored as | Printed |
|---|---|---|
| Chapter / section of the handbook | `Section#title` + `Section#heading_level` | Template writes `\chapter{title}` / `\section{title}` |
| Chapters in the front matter | `\chapter` / `\section` in `Handbook#intro` | As typed; sections count on after them |
| Labels on a module page (LV‑Nr., Lernziele / Learning objectives, …) | Template, one set per language | Handbook language (single module PDF: module's language) |
| Title page | `Handbook#title`, `#subtitle`, `#issue_date` | Template |

**Section titles are plain text on the `Section`.** The frontend offers suggestions; the chosen or typed text is sent to the backend and saved in `Section#title`. Numbers are never stored.

- Suggestions come from `Handbook::HeadingSuggestion` (`name_de`, `name_en`, `heading_level`), e.g. "Pflichtmodule Informatik" / "Compulsory modules Computer Science". Picking one copies the name in the handbook's language into `Section#title` and sets `heading_level`.
- Staff can add their own suggestions (only a German and an English name).
- No link from `Section` to the suggestion: editing a suggestion never changes existing handbooks; a typed title needs no suggestion.

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `name_de` | DB column | Heading for German handbooks |
| `name_en` | DB column | Heading for English handbooks |
| `heading_level` | DB column (Enum) | Default level when picked: `chapter`, `section` |
| `name_for(language)` | Method | `name_de` or `name_en` |

```admonish note "Old data"
Old Gruppierungen have Name DE and Name EN, but EN is mostly empty, even in English handbooks. The import fills `Section#title` from the name in the handbook's language and seeds the suggestions from the distinct DE / EN pairs.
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
| Handbook (draft / official) | Preamble (`Handbook#latex_header` or built‑in `de` / `en`), title page, TOC, `Handbook#intro`, per section `\chapter` / `\section` + intro + modules + outro, `Handbook#outro`, `\end{document}` |
| Single module | Preamble in the module's language, one module page |

- Page break before each chapter, module page layout, label sets: all in the template.
- A change of layout is a code change for all handbooks. A single handbook can only replace the preamble (`Handbook#latex_header`), e.g. for an extra package.

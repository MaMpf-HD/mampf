# Old System: LaTeX Structure

How the old system stores the LaTeX of a handbook, how the records relate, how the PDF is put together from them, and what the printed result looks like. The new design is in [LaTeX: Old → New](22-latex.md), the migration in [LaTeX Migration](23-latex-migration.md).

Sources:

- Screenshots of the Modulhandbuch tab (LatexElementeListe, LatexLayoutListe, Gruppierung, Zusammenstellung), Course tab and Git → Export, example *Informatik BSc 100%, SoSe 2026*.
- The printed handbook *Module Handbook Master Data and Computer Science (DaCS), version as of 15.07.2026* (84 pages), the output of the old system.

---

## Records

The LaTeX of one printed handbook is spread over records of four kinds:

| Record | Per | LaTeX fields | Other fields |
|---|---|---|---|
| **Modulhandbuch** | study program + PO (no semester) | none | `Name`, `Kurz`, `Expire Date`, `Default Sprache`, `Info` |
| **Latex Element** | Modulhandbuch + Semester + element type (`Header`, `Intro`, `Footer`) | `Latex Source` | `Info` (describes the LaTeX), `History` |
| **Gruppierung** | Modulhandbuch + Semester | `Latex Intro`, `Latex Extro` | `Name DE/EN` (printed heading), `Kurz DE/EN` (sort key "01 …"), `Überschrift in Tex als` (heading level, e.g. Section), `Vorsemester Gruppierung`, `Info`, `History` |
| **Modul** | Code + Semester (shared by all Modulhandbücher) | every text field (DE + EN) | `Erstellt`, `Geändert` |

The Zusammenstellung links a Gruppierung to its Module, with a position (a sort key with gaps).

```
Modulhandbuch (no semester)
└── per Semester
    ├── Latex Element  Header    Latex Source
    ├── Latex Element  Intro     Latex Source
    ├── Latex Element  Footer    Latex Source
    └── Gruppierung (ordered by "01 …" in Kurz DE)    Latex Intro, Latex Extro, Überschrift in Tex als
        └── Zusammenstellung: position → Modul (Code + Semester)    module text fields
```

- There is **no record for "this handbook in this term"**. "Informatik BSc 100%, SoSe 2026" is only the selector pair `Modulhandbuch → Semester` on top of each list.
- So the three Latex Elemente and the Gruppierungen are the only per-term data of a handbook. Status, language and date have no home of their own.
- Each edit form shows `created_at/by` and `updated_at/by` (old: `tst_create` / `tst_change`), e.g. Latex Element [788]: created 2026-01-21 13:11:44 by Priemuth-Schmid, changed at the same time by `[X]` (bulk copy). The old `History` text log is a separate field and is empty here; it is not carried over (see [History](18-history.md)).

---

## The Three Latex Elemente

Exactly three per Modulhandbuch and Semester. Their content, as described in their `Info` text:

| Element | Contains |
|---|---|
| **Header** | `\documentclass[…]{scrreprt}`, packages, settings; ends with `\begin{document}`. Record [788] starts with `% Start Header`, `fontsize=11pt`, `ngerman`, `paper=a4` |
| **Intro** | Title page, Präambel, table of contents, chapter "Studienverlaufspläne", then chapter "Pflichtbereich" up to the section "Pflichtmodule Informatik". Note in `Info`: "Achtung: Das Datum muss noch aktualisiert werden!" |
| **Footer** | Only `\end{document}` |

- The date on the title page is typed inside the Intro LaTeX and must be changed by hand every semester.
- Header and Footer are technical and almost the same everywhere, yet stored again for every Modulhandbuch and Semester (16 programs × 2 semesters a year).
- `Source: anzeigen / nicht anzeigen` shows the raw LaTeX in the list; otherwise only `Info` is visible.
- **LatexLayoutListe** shows the same records with the same edit form (record [788] in both). It is a second menu entry, not a second kind of record.

```admonish warning "Two meanings of \"preamble\""
- **Präambel** (in the Intro `Info` text) is a piece of handbook *text*: the university's qualification objectives. In DaCS it is printed as section 1.1, **after** the table of contents.
- In LaTeX, **preamble** means everything before `\begin{document}`, i.e. the old **Header**.

The docs use **LaTeX layout** for the second and **Präambel** only for the text.
```

---

## Gruppierung: LaTeX Around the Modules

Example: Gruppierung [1537], *01 Pflichtmodule Informatik*, SoSe 2026 (Modulhandbuch tab):

| Field | Value |
|---|---|
| `Name DE` | Pflichtmodule Informatik (printed heading) |
| `Kurz DE` | 01 Pflichtmodule Informatik (the "01" is the order) |
| `Vorsemester Gruppierung` | 2025/26 WiSe - Pflichtmodule Informatik |
| `Überschrift in Tex als` | Section |
| `Latex Intro` | `Nachfolgend sind die Pflichtmodule der Informatik beschrieben. … Studienverlaufsplan Option 1 auf Seite \pageref{Studverlplanoption1}. \\` |
| `Latex Extro` | `\newpage` |
| `Info` | "Hier steht die Einleitung zu "Pflichtmodule Informatik" und am Ende der Befehl "\newpage"." |

- `Latex Intro` is printed after the heading and before the first module; `Latex Extro` after the last module.
- The Course tab shows the same Gruppierung with a reduced form: no `Latex Intro / Extro`, no heading level, no `Vorsemester`.
- `\pageref{Studverlplanoption1}` points to a label in the **Intro** Latex Element: the records depend on each other's LaTeX.

### Chapters live inside the LaTeX text

The outline of the printed handbook is not stored as records. Informatik BSc 100%, SoSe 2026:

| Where | Hidden heading |
|---|---|
| End of the **Intro** Latex Element | chapter "Pflichtbereich" |
| `Latex Extro` of *02 Pflichtmodule Mathematik* | chapter "Wahlbereich", up to the section "Wahlmodule Informatik" |
| *06 Wahlbereich Übergreifende Kompetenzen* | printed as a chapter (`Überschrift in Tex als`) |

Reordering Gruppierungen can therefore move a chapter heading to the wrong place, and the list does not show the real outline. The `Info` texts exist only to explain what the hidden LaTeX does.

---

## How the PDF Is Built

Inferred from the `Info` texts (the generator itself is not visible) (?):

```
Header                      \documentclass … \begin{document}
Intro                       title page (date), Präambel, TOC, Studienverlaufspläne, \chapter{Pflichtbereich}
for each Gruppierung, ordered by Kurz DE:
    heading                 Name DE/EN as "Überschrift in Tex als"
    Latex Intro
    for each Modul, ordered by position:
        module page         text fields of the Modul
    Latex Extro             \newpage, or the next chapter heading
Footer                      \end{document}
```

Where it is triggered:

| Screen | Action |
|---|---|
| Modulhandbuch → Zusammenstellung | **Draft PDF** (all modules), **PDF** (released only), **Check PDF generation of all modules**, PDF per module |
| Gruppierung lists | PDF per Gruppierung |
| Output → Latex | generate the handbook LaTeX |
| Dozent → Course-Liste | single module PDF |

---

## The Printed Result: Informatik MSc DaCS (15.07.2026)

What the generator produces, page by page. The "Old source" column is inferred from the structure above (?): the printed PDF does not say which record a text came from.

| Pages | Printed | Old source (inferred) |
|---|---|---|
| 1 | **Title page** (see below) | Intro Latex Element |
| 2–3 | **Contents** | Intro (`\tableofcontents`) |
| 4–7 | **1 Qualification objectives, profile, and particularities**: 1.1 *Preamble – Qualification objectives of Heidelberg University*, 1.2 Profile, 1.3 Subject-specific objectives, 1.4 Generic objectives, 1.5 Particularities (1.5.1–1.5.3 as subsections) | Intro |
| 8 | **2 Model study plan and mobility**: 2.1 Model study plan (a simple CP table per year), 2.2 Mobility window | Intro |
| 9–15 | **3 Compulsory modules**: intro text (bullet summary of each module), then 5 module pages (IMS, IMP, IAF, IMT, IMC) | Gruppierung (chapter) + Latex Intro |
| 16–17 | **4 Elective modules**: intro text; 4.1 *Module assignment to subject areas* with Table 4.1 | Gruppierung Latex Intro, or an Extro (?) |
| 18–75 | **4.2 Modules from computer science**: one line ("in alphabetical order"), then 33 module pages | Gruppierung (section) |
| 76–78 | **4.3** Modules from BSc/MSc Mathematics (4.3.1, 4.3.2 as subsections), **4.4** MSc Physics, **4.5** MSc Computer Engineering: text only, no module pages | Latex Extro of 4.2, or Gruppierungen without modules (?) |
| 79–84 | **5 Interdisciplinary competencies**: intro text, then 4 module pages (MLat, IInd, IBil, IAus) | Gruppierung (chapter) + Latex Intro |
| – | Nothing after the last module page | Footer = `\end{document}` |

### Title page

| Printed | Kind |
|---|---|
| "Module Handbook / Master Course of Studies "Data and Computer Science"" | Title |
| "Universität Heidelberg / Fakultät für Mathematik und Informatik" | Fixed for all handbooks |
| "Version as of 15.07.2026" | Issue date, typed by hand |
| "corresponding to examination regulations of 22.07.2010 with changes dated 03.02.2013, 29.09.2021 and 05.10.2022" | PO line |
| Form of study, type of study, regular period, credit points, location, number of places, fee | Facts block about the program |

### Module page

Fixed layout, one or more pages per module: a header box (LV-Nr., Name, Abbreviation, CP, Duration, Offered, Format, Workload, Availability, Language, Lecturer(s), Examination scheme), then labelled rows (Learning objectives, Learning content, Requirements for participation, Requirements for the assignment of credits and final grade, Useful literature).

- **Labels are in the handbook's language, text in the module's language.** IT-Sicherheit 2 / 3 and Projektseminar Biomedizinische Bildanalyse are German text under English labels.
- **Abbreviation is free text**: "IITS2, ITSec2".
- Empty fields still print their label (e.g. *Useful literature* empty for IMS, IAuPl).
- Module texts use `- ` lines as lists and keep line breaks.

### Observations

- **The Präambel is a university-wide text** ("included in the module handbooks for all university disciplines"), printed as 1.1, after the TOC.
- **Chapters 1 and 2 are pure text** (several sections, a table). Only chapters 3–5 hold modules.
- **Sections without modules exist**: 4.1 (table), 4.3, 4.4, 4.5 (lists or one paragraph pointing to another handbook).
- **Typed section numbers go stale**: chapter 4 says "Section 2.3" twice; today that section is 4.2.
- **Hand-typed tables repeat data**: Table 4.1 lists modules × subject areas (VC, SE, SC, AM, AT, CE) by hand, and already differs from the module pages ("Inverse Probleme" vs. "Inverse Problems"; MKTP6 listed but without a module page).
- **No text after the last module**: there is no handbook-level closing text.

---

## Each Semester

1. **Copy:** `copy to next Semester` copies the three Latex Elemente and all Gruppierungen (with Zusammenstellung) of every Modulhandbuch. Latex Element [788] and Gruppierung [1537] for SoSe 2026 have `tst_create` 2026-01-21 13:11:44 / 13:11:45, `tst_change` at the same time with user `[X]`, and an empty `History`: created in one bulk run, not edited since.
2. **Adjust:** update the date in the Intro LaTeX, update Studienverlaufspläne, rename or reorder Gruppierungen, edit Latex Intro / Extro.
3. **Check and print:** Check PDF generation, Draft PDF, PDF.

**Git → Export** writes these LaTeX records to files that are committed to Git: tree Modulhandbuch → Semester → Gruppierung → Intro / Extro; counts "Modulhandbücher: [16], Semester: [265], Latex-Daten: [1329]", started by hand (`Files erzeugen`). Module texts are not included. It is a backup of the LaTeX records, not a history of the module descriptions.

---

## Problems

| Problem | Effect |
|---|---|
| Date typed inside the Intro LaTeX | Easy to forget; the `Info` text has to warn about it |
| Header / Footer copied per handbook and semester | Same LaTeX stored hundreds of times |
| Chapters hidden in Intro / Latex Extro | Outline not visible; reordering breaks it |
| Order by number prefix in `Kurz DE` | Renumbering by hand, gaps |
| Section numbers typed in text | References go stale ("Section 2.3" for 4.2) |
| Tables that repeat module data typed by hand | Out of sync with the module pages (Table 4.1) |
| `Info` explains hidden LaTeX | Notes go stale |
| No record per handbook and term | No place for status, language, issue date |

---

## Old → New (short)

Full design in [LaTeX: Old → New](22-latex.md); step by step in [LaTeX Migration](23-latex-migration.md).

| Old | New |
|---|---|
| Header | `Handbook::LatexLayout`, reusable, picked per handbook |
| Intro (title page, TOC, Präambel, Studienverlaufspläne, opening chapters) | `Handbook#intro`, as is |
| Footer | Template |
| Gruppierung | `Section` (`title`, `heading_level`, `intro`, `outro`, `info`, `position`, `cloned_from`); intro / outro as is |
| Chapter heading in a Latex Extro | Stays in `Section#outro`; reported by the import |
| Zusammenstellung | `SectionEntry` |
| Modul text fields | `ModuleEdition` text fields |
| Latex Element `Info`, LatexLayoutListe, Git Export | Dropped |

```admonish note "Headers of the 16 programs"
Only the Header of Informatik BSc 100% is in the screenshots. The migration copies every Header into a `LatexLayout` as it is; grouping near-duplicates is left for later (see [LaTeX Migration](23-latex-migration.md)).
```
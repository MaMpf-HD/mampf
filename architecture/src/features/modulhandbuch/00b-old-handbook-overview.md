# Current Handbook Overview

Following this the list of all possible view options in ModuleHandbook at the moment

```
Portfolio_Modulhandbuch
├── Course
│   ├── Course (Liste)
│   ├── Code                          → Edit
│   ├── CourseCycle
│   ├── CourseSource
│   ├── Fachgebiet
│   ├── Semester
│   ├── ModulhandbuchListe            → Edit
│   ├── ModulhandbuchGruppierungListe → Edit
│   └── ModulhandbuchZusammenstellungListe
├── Modulhandbuch
│   ├── Intro
│   ├── ModulhandbuchListe            → Edit
│   ├── ModulhandbuchGruppierungListe → Edit
│   ├── ModulhandbuchZusammenstellungListe
│   ├── LatexElementeListe            → Edit
│   └── LatexLayoutListe              → Edit
├── StudDekanin
│   ├── Intro
│   ├── CodeList                      → Edit
│   ├── ModulListe                    → Edit
│   ├── LSF-SortierungListe           → Edit
│   └── SemesterList                  → Edit
├── Dozent
│   ├── Intro
│   └── CourseListe                   → pdf (PdfExportExample)
├── Output
│   ├── Output (Latex)
│   └── Output_Html (html / JSON)
├── Git
│   └── Export
└── Abfragen
    ├── Info
    └── Liste
```

## Core Flow

**Once / rarely: base data** (Course tab)
- In the Course tab, Codes (module identity: Kurz, Name, Fachgebiet, Info), Modulhandbücher (one per program + PO, e.g. "Informatik BSc 100%", "… alt") and lookups (Fachgebiet, Course Cycle, Course Source) are created.
- Semesters are created in advance (up to 2030).
- New PO: new Modulhandbuch; the old one gets an Expire Date.

**Every semester**
1. **Copy:** Semester list → `copy to next Semester` on the current semester. Copies **everything** to the next semester: all Module, all Gruppierungen + Zusammenstellung, all Latex Elemente, for every Modulhandbuch (confirmed by staff). Copied Module get Course Source "02 Semester‑Copy".
2. **Update module texts:** one Modul per (Code, Semester), shared by all Modulhandbücher of that semester; every field DE + EN, usually only one filled.
   - Dozent: creates new Module or corrects own ones (Dozent tab) → Course Source "03 / 04 durch Dozent" (?)
   - StudDekanin / Course tab: edit any Modul.
3. **Review and release:** a Modul has a status `created` / `checked` / `published`, set by hand; nothing changes it automatically. **Release (Freigabe) is done by the Studiendekan** (Output_Html: module data "must be released by the Studiendekan" after entry). StudDekan filters by Quelle to see what Dozenten changed. Where exactly the status is set is not visible in the PDFs (?).
4. **Adjust handbooks** (Modulhandbuch tab), per Modulhandbuch + Semester:
   - Gruppierung: names, order, Latex Intro / Extro
   - Zusammenstellung: add / remove Module, set positions
   - Latex Elemente: update Intro (date, Studienverlaufspläne)
5. **Check:** `Check PDF generation of all modules`, then Draft PDF (all Module) → PDF (released only).
6. **Publish:**
   - Output → Latex: generate the handbook LaTeX → PDF
   - Websites read Output html/JSON live (released only; `draft=1` shows unreleased, without login)
   - Git → Export: dump LaTeX records to files for version history


## How a Handbook Is Built

Source: screenshots of the Modulhandbuch tab and its Course tab copies, example *Informatik BSc 100%, SoSe 2026*. The tab's info text: "Im Modulhandbuch-Modul werden die Modulhandbücher angelegt, die Gruppierungen der Modulhandbücher angelegt, die Module den Gruppierungen innerhalb der Modulhandbücher zugeordnet, die Latex Elemente der Modulhandbücher erfasst und gepflegt."

A handbook is made of four kinds of records. Only the first is independent of the semester:

```
Modulhandbuch (no semester)                        → StudyProgram
└── per Semester
    ├── Latex Elemente: Header, Intro, Footer       → LatexLayout, Handbook#intro, export template
    └── Gruppierungen, ordered by the "01 …" prefix → Section
        └── Zusammenstellung: Module                → SectionEntry → ModuleEdition
```

There is no handbook record per semester. "Informatik BSc 100%, SoSe 2026" is only the selector pair `Modulhandbuch → Semester` above each list. In the new model this pair becomes its own record (`Handbook`), which carries the status, language and intro.

### 1. Modulhandbuch: the study program

- One per study program and PO version, 16 in total (e.g. "Informatik BSc 100%" and "Informatik BSc 100% alt").
- Fields: `Name`, `Kurz`, `Expire Date` (three selects: year, month, day), `Info`. The Modulhandbuch tab adds `Default Sprache`.
- `Info` holds the PO and its validity ("nach der neuen PO vom 05.10.2022, gültig ab WiSe 2021/22").
- `Expire 2099-01-01` means "no end". Old POs have real dates (2024-01-01 … 2026-01-01), and today 8 of the 16 are expired.
- `[n]` instead of `delete`: probably the number of Gruppierungen over all semesters (MaM: 1; Informatik BSc 100%, valid since WiSe 2021/22: 64 ≈ 11 semesters × 5–6). So a Modulhandbuch can never be deleted once it was used.
- `History` is a text log, one block per save: `[2022-11-14 11:14:26] user_id:[42]`, then one line per changed field: `[field][new]: <new value>` and, if there was one, `[field][old]: <old value>` (e.g. Modulhandbuch [13]: `[name_kurz][new]` / `[name_kurz][old]`). The user appears only as an id.

→ `StudyProgram` (`name`, `short_name`, `default_language`, `expires_on`, `info`). The log is dropped → [History](18-history.md).

### 2. Latex Elemente: header, intro, footer

Exactly three records per Modulhandbuch and Semester, each with raw LaTeX (`Latex Source`) and a description of it (`Info`):

| Element | Content (from `Info`) |
|---|---|
| `Header` | Document class, packages, settings; ends with `\begin{document}` |
| `Intro` | Title page, Präambel, table of contents, chapter "Studienverlaufspläne", then chapter "Pflichtbereich" up to the section of the first Gruppierung. Note in `Info`: "Achtung: Das Datum muss noch aktualisiert werden!" |
| `Footer` | Only `\end{document}` |

- `Source: anzeigen / nicht anzeigen` shows the raw LaTeX in the list.
- `LatexLayoutListe` shows the same records and the same edit form. Its own purpose is unclear (?).
- Header and Footer are technical and the same every time, yet they are stored per handbook and semester: 16 programs × 2 semesters a year.
- The date on the title page is edited by hand inside the LaTeX each semester.

Details: [Old System: LaTeX Structure](00d-old-latex-structure.md).

→ Header → `LatexLayout` (picked per handbook); Footer → export template; Intro → `Handbook#intro`, as is. `title` / `issue_date` on `Handbook` are management fields, not printed.

### 3. Gruppierung: the sections

An ordered list per Modulhandbuch and Semester. Informatik BSc 100%, SoSe 2026:

| Kurz DE | Modules | Note (`Info`) |
|---|---|---|
| 01 Pflichtmodule Informatik | 13 | intro; ends with `\newpage` |
| 02 Pflichtmodule Mathematik | 8 | intro; **after the modules: chapter "Wahlbereich" up to section "Wahlmodule Informatik"** |
| 03 Wahlmodule Informatik | 14 | intro; ends with `\newpage` |
| 06 Wahlbereich Übergreifende Kompetenzen | 4 | intro to the **chapter** |
| 07 Anwendungsgebiet | 0 | "neu zum WS 16/17, tlw. neu zum WS 24/25" |

- **Order = number prefix in `Kurz DE`**, with gaps (01, 02, 03, 06, 07). `Name DE` is the printed heading. `Name EN` / `Kurz EN` stay empty.
- `delete` only for an empty Gruppierung (here 07); otherwise `[n]` = number of modules.
- `copy` per row; a `PDF` per Gruppierung.
- Edit form in the Course tab: `Modulhandbuch`, `Semester`, `Name DE/EN`, `Kurz DE/EN`, `Info`, `History`. The Modulhandbuch tab adds `Vorsemester Gruppierung` (the same Gruppierung one semester earlier), `Überschrift in Tex als` (heading level), `Latex Intro`, `Latex Extro`.
- `Info` is a note on what the LaTeX intro / extro contains, because that LaTeX is not visible in the list.

**Chapters are not records.** The outline of the printed handbook is partly hidden in LaTeX text:
- "Pflichtbereich" is written at the end of the `Intro` Latex Element.
- "Wahlbereich" is written into the `Latex Extro` of "02 Pflichtmodule Mathematik".
- "Wahlbereich Übergreifende Kompetenzen" is a Gruppierung printed as a chapter (`Überschrift in Tex als`).

So reordering Gruppierungen can move a chapter heading to the wrong place, and the list does not show the real outline.

→ `Section` (`title`, `position`, `heading_level`, `intro`, `outro`, `cloned_from`). Gruppierungen printed as chapters get `heading_level: chapter`; chapter headings written inside an Extro are taken over as is and reported by the import (see [LaTeX Migration](23-latex-migration.md)).

### 4. Zusammenstellung: which module goes where

- Per Modulhandbuch and Semester: every Gruppierung with its module count (`Pflichtmodule Informatik [13]`) and `ADD: <select>`.
- Each module row: `[CODE] Name`, a `PDF` (single module), `Delete`.
- The Course tab sorts modules by code. The Modulhandbuch tab has an editable position field (only a sort key, with gaps).
- A row points to the Modul of that Code in that Semester. That Modul is shared: the same *IAD, SoSe 2026* is listed in every Modulhandbuch that adds it.
- An empty Gruppierung stays in the list ("Anwendungsgebiet [0]"). Whether it is printed is not visible.

→ `SectionEntry` (`section`, `module_edition`, `position`). A `ModuleEdition` appears at most once per `Handbook`.

### How a semester's handbook comes into being

1. **Copy:** `copy to next Semester` copies Gruppierungen, Zusammenstellung and Latex Elemente of every Modulhandbuch. The screenshots show the trace: Gruppierung [1537] and Latex Element [788] for SoSe 2026 have `tst_create` 2026-01-21 13:11:45 / 13:11:44, `tst_change` with the same time, and an empty `History`. They were created in one bulk run and not edited since. `tst_change` shows `[X]` instead of a name.
2. **Adjust:** rename or reorder Gruppierungen, add or remove modules, update the date and study plans in the `Intro` LaTeX.
3. **PDF:** `Header` + `Intro` + for each Gruppierung (`Latex Intro` + modules + `Latex Extro`) + `Footer` (?).

### What Changes in MaMpf

| Old | Problem | New |
|---|---|---|
| No record per handbook and semester | No place for status, language, issue date | `Handbook` (`StudyProgram` + `Term`) |
| Order by number prefix in `Kurz` | Renumbering by hand, gaps | `position`, drag and drop |
| Chapters written inside LaTeX intros / extros | Outline hidden, breaks on reordering | `Section` with `heading_level` |
| Header / Footer stored per handbook and semester | Same LaTeX copied every semester | One export template |
| Date edited inside LaTeX | Easy to forget (note in `Info`) | `issue_date` field, required before publishing |
| `Name/Kurz DE + EN` | EN mostly empty | One language per handbook |
| `Info` describes hidden LaTeX | Notes go stale | Intro / outro visible in the editor |
| History as text log with user ids; Git Export of LaTeX | Hard to read, missing on Modul | Dropped: final version per term only, "last changed by" ([History](18-history.md)) |
| Same screens in Course and Modulhandbuch tab | Small differences between copies | One screen; roles decide the actions |



## All possible screens with its variation 
* there is a lot of **duplicate screens**. Most likely: in this framework **access is granted per tab**. So each role gets its own tab with copies of the screens it needs

  | Tab | Info text (translated) | Can do |
  |---|---|---|
  | Course | Module data is maintained. | everything, including lookups and Semester |
  | StudDekanin | Codes are maintained, modules are maintained, modules are released. | Codes, Module, Freigabe, LSF, Semester + copy |
  | Modulhandbuch | Handbooks and groupings are created, modules assigned to groupings, LaTeX elements maintained. | Modulhandbuch, Gruppierung, Zusammenstellung, Latex |
  | Output | Generates data for web and PDF output. | generate LaTeX, docs of the public html/JSON scripts |
  | Dozent | New modules can be created and modules corrected. | correct Module (create / copy also present), pdf |
  | Abfragen | Access to the database via stored SQL queries. | raw SQL (framework feature, planned to drop) |
  | (none) | – | read released data via html/JSON (public) |

  Full texts: [Old system: all screens](20-old-handbook-system-all-screens.md).

  Who uses which tab: see [Roles & Permissions](00c-roles-and-permissions.md).


* There is some variations between these duplicates.

For MaMpf: one screen per thing; roles decide which actions are shown. No duplicate screens to migrate.

So final list of all possible screens with its variation:

* **Module list** (Course - Liste / StudDekanin Modul Liste / Dozent Course-Liste)

  | | Course | StudDekanin | Dozent |
  |---|---|---|---|
  | Filter | Semester, Fachgebiet, Sprache | Semester, Fachgebiet, Sprache, **Quelle** | Semester, Fachgebiet, Sprache |
  | Extra | — | **Ansicht, Extra Feld 1–4** | — |
  | Columns | Semester, Fachgebiet, Code, Name, PDF | Code, PDF only | Semester, Fachgebiet, Code, Name, pdf |
  | edit | all rows | all rows | **only some rows** |
  | copy | yes | yes | yes |
  | delete | only if unused, else `[n]` | **on every row**, even used ones | only if unused, else `[n]` |
  | Neu | yes | yes | yes |

  The edit forms for Course and Dozent are not in the PDFs. Only the StudDekanin Modul Edit form is there.

* **Code** (Course Code Liste / StudDekanin Code Liste)
  - Same actions: edit, copy, delete-if-unused, Neu.
  - Same edit form.
  - The only difference is that Course shows a `tst_change` column.

* **Semester** (Course / StudDekanin)
  - Identical, including `copy to next Semester`.

* **Modulhandbuch** (Course / Modulhandbuch)

  | | Course | Modulhandbuch |
  |---|---|---|
  | List column `L` (language) | no | yes |
  | Edit `Default Sprache` | no | yes |

* **Gruppierung** (Course / Modulhandbuch)

  | | Course | Modulhandbuch |
  |---|---|---|
  | Header selector | Modulhandbuch → Semester | Modulhandbuch → Semester → **Source** (anzeigen / nicht anzeigen) |
  | List | same: edit, copy, delete-if-empty, PDF per Gruppierung | same |
  | Edit form | Name/Kurz DE+EN, Info | + **Vorsemester Gruppierung, Überschrift in Tex als, Latex Intro, Latex Extro** |

* **Zusammenstellung** (Course / Modulhandbuch / Output - Latex)

  | | Course | Modulhandbuch | Output - Latex |
  |---|---|---|---|
  | ADD / Delete module | yes | yes | **yes** |
  | Position field (editable) | no, sorted A–Z | **yes** | no |
  | PDF per module | yes | yes | no |
  | Handbook PDF | PDF | **Draft PDF + PDF** | (generate LaTeX) |
  | Language shown in header | no | yes ("- de") | no |
  | Check PDF generation of all modules | no | **yes** | no |

Only in one tab
* **Latex Elemente / Latex Layout** (Modulhandbuch)
* **LSF-Sortierung** (StudDekanin)
* **Course Cycle**, **Course Source**, **Fachgebiet** (Course)
* **Git Export**
* **Abfragen**

---

## Roles

Roles and who may do what (old tabs, official notes, new roles) are kept in one place: [Roles & Permissions](00c-roles-and-permissions.md).

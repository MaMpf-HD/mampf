# Old Handbook System

* Every screen in detail: [Old System: All Screens](20-old-handbook-system-all-screens.md)
* Modulhandbuch is one application of a generic Portfolio framework.
* Access is granted per tab (Abfragen → Info: "Der User muss Zugriff auf das Modul haben")
   * each group of users gets its own tab with copies of the screens it needs
   * → the same screens appear several times, with small differences

| Tab | Info text (translated) | Can do |
|---|---|---|
| Course | Module data is maintained. | everything, incl. lookups and Semester; widest view, but lacks newer features (Default Sprache, Latex Intro/Extro, positions, Draft PDF) |
| StudDekanin | Codes are maintained, modules are maintained, modules are released. | Codes, Module (with Quelle filter), Freigabe, LSF, Semester + copy |
| Modulhandbuch | Handbooks and groupings are created, modules assigned to groupings, LaTeX elements maintained. | Modulhandbuch, Gruppierung, Zusammenstellung (with positions), Latex Elemente, Draft PDF / PDF |
| Output | Generates data for web and PDF output. | generate LaTeX; docs of the public html / JSON scripts |
| Dozent | New modules can be created and modules corrected. | correct Module (`edit` on some rows only), `Neu`, `copy`, pdf |
| Git | – | dump the LaTeX records to files (backup) |
| Abfragen | Access to the database via stored SQL queries. | raw SQL (framework feature; stored list empty) |
| (no login) | – | read released data via html / JSON scripts; `draft=1` shows unreleased data to anyone |

* For MaMpf: one screen per thing; the role decides which actions are shown ([Roles & Permissions](00c-roles-and-permissions.md)).

## Yearly flow

**Base data** (once / rarely, Course tab)
* Codes: module identity (Kurz, Name, Fachgebiet, Info)
* Modulhandbücher: one per program + PO, e.g. "Informatik BSc 100%", "… alt"
* Lookups: Fachgebiet, Course Cycle, Course Source
* Semesters: created in advance (up to 2030)
* New PO: new Modulhandbuch; the old one gets an Expire Date

**Actions** in each semester

1. **Copy**
   * Where: Semester list → `copy to next Semester` on the current semester
   * Scope: **everything** of the semester, for every Modulhandbuch
      * all Module, Gruppierungen + Zusammenstellung, Latex Elemente (confirmed by staff)
   * Effect: copied Module get Course Source "02 Semester‑Copy"
   * Note: copies show `tst_create` = `tst_change`, user `[X]`, e.g. Latex Element [788], Gruppierung [1537] (2026‑01‑21 13:11:44)
2. **Update module texts**
   * Where: Module lists (Course, StudDekanin, Dozent)
   * Scope: one Modul per (Code, Semester)
   * Effect: every Modulhandbuch of that semester that contains the Modul
   * Note:
      * every field DE + EN, usually only one filled
      * Dozenten correct their rows → Course Source "03 / 04 durch Dozent"
      * StudDekanin / Course edit any Modul
3. **Review and release**
   * Where: not visible in the screenshots ([To Verify](pending-thing-need-to-verify.md) §2)
   * Scope: one Modul; status `created` / `checked` / `published`, set by hand
   * Effect: only released Module go into the PDF (not the Draft PDF) and the public scripts
   * Note: release (Freigabe) is the Studiendekan's step (Output_Html: module data "must be released by the Studiendekan")
4. **Adjust handbooks**
   * Where: Modulhandbuch tab
   * Scope: one Modulhandbuch + Semester
   * Effect:
      * rename / reorder Gruppierungen, edit their Latex Intro / Extro
      * add / remove Module, set positions
      * update the date and Studienverlaufspläne in the Intro LaTeX
5. **Check**
   * Where: Modulhandbuch → Zusammenstellung
   * Effect: `Check PDF generation of all modules`, Draft PDF (all Module), PDF (released only)
6. **Export LaTeX**
   * Where: Output → Latex
7. **Public pages**
   * Where: external websites read the Output_Html scripts live
   * Note: released only; `draft=1` shows unreleased, without login
8. **Back up LaTeX**
   * Where: Git → Export (`Files erzeugen`)
   * Effect: LaTeX records (not module texts) written to files for Git

## How a handbook is stored

* Four kinds of records; only the first is independent of the semester.

| Record | Per | LaTeX fields | Other fields | New |
|---|---|---|---|---|
| **Modulhandbuch** | study program + PO | – | `Name`, `Kurz`, `Expire Date`, `Default Sprache`, `Info` | `HandbookSeries` |
| **Latex Element** | Modulhandbuch + Semester + type (`Header`, `Intro`, `Footer`) | `Latex Source` | `Info` (describes the LaTeX) | `LatexLayout`, `Handbook#intro`, template |
| **Gruppierung** | Modulhandbuch + Semester | `Latex Intro`, `Latex Extro` | `Name DE/EN` (heading), `Kurz DE/EN` (sort key "01 …"), `Überschrift in Tex als` (heading level), `Vorsemester Gruppierung`, `Info` | `Section` |
| **Zusammenstellung** | Gruppierung + Modul | – | position (sort key with gaps) | `SectionEntry` |
| **Modul** | Code + Semester, shared by all Modulhandbücher | every text field (DE + EN) | `Erstellt`, `Geändert` | `ModuleEdition` |

* **No record for "this handbook in this term"**
   * "Informatik BSc 100%, SoSe 2026" is only the selector pair `Modulhandbuch → Semester` above each list
   * status, language and issue date have no home
   * New: this pair becomes `Handbook`
* **Latex Elemente**: exactly three per Modulhandbuch + Semester
   * `Header`: `\documentclass[…]{scrreprt}`, packages, settings; ends with `\begin{document}`
   * `Intro`: title page, Präambel, TOC, chapter "Studienverlaufspläne", then chapter "Pflichtbereich"
      * date typed by hand (`Info`: "Achtung: Das Datum muss noch aktualisiert werden!")
   * `Footer`: only `\end{document}`
   * Note: Header and Footer almost identical everywhere, yet stored per Modulhandbuch + Semester
   * Note: `LatexLayoutListe` shows the same records again (second menu entry, not a second kind of record)
* **Gruppierung** (example [1537], *01 Pflichtmodule Informatik*)
   * `Latex Intro`: "Nachfolgend sind die Pflichtmodule … auf Seite \pageref{Studverlplanoption1}." (label is in the Intro Latex Element)
   * `Latex Extro`: `\newpage`
   * `Info`: explains what the hidden LaTeX does
   * Order: number prefix in `Kurz DE`, with gaps (01, 02, 03, 06, 07)
   * `Name EN` / `Kurz EN`: mostly empty
* **Chapters are not records**
   * "Pflichtbereich": end of the Intro
   * "Wahlbereich": `Latex Extro` of *02 Pflichtmodule Mathematik*
   * *06 Wahlbereich Übergreifende Kompetenzen*: a Gruppierung printed as a chapter
   * Effect: reordering Gruppierungen can move a chapter heading to the wrong place
* **Change tracking**
   * most edit forms: read‑only `History` text log (`[time] user_id:[42]`, then `[field][new]` / `[field][old]`)
   * `tst_create` / `tst_change` (on Modul: `Erstellt` / `Geändert`)
   * Modul form: no `History`
   * Git → Export: LaTeX records only

## How the PDF is built

* Inferred from the `Info` texts; the generator itself is not visible ([To Verify](pending-thing-need-to-verify.md) §0)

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

* Triggered from:
   * Modulhandbuch → Zusammenstellung: Draft PDF, PDF, Check PDF generation, PDF per module
   * Gruppierung lists: PDF per Gruppierung
   * Output → Latex
   * Dozent → Course‑Liste: single module PDF

## Problems and what changes

* Each problem became a requirement ([Requirements](00a-requirements.md))

| Old | Problem | New | Requirement |
|---|---|---|---|
| No record per handbook and term | No place for status, language, issue date | `Handbook` (`HandbookSeries` + `Term`) | R-HB-1, R-RP-5 |
| Same screens in several tabs | Small differences between copies | One screen; roles decide the actions | R-GE-2 |
| DE + EN for every field | EN mostly empty | One language per description / handbook | R-DE-4 |
| Order by number prefix in `Kurz` | Renumbering by hand, gaps | Drag and drop | R-HB-5 |
| Chapters hidden in Intro / Latex Extro | Outline invisible, breaks on reordering | `Section` with `heading_level` | R-HB-2 |
| Header / Footer copied per handbook and semester | Same LaTeX stored hundreds of times | Reusable `LatexLayout` | R-BD-8 |
| Date typed inside the Intro LaTeX | Easy to forget | `issue_date` required before publishing | R-RP-6 |
| Section numbers typed in text | Go stale ("Section 2.3" for today's 4.2) | Generated numbering, `\ref` / `\label` | R-HB-8 |
| `Info` explains hidden LaTeX | Notes go stale | Intro / outro visible in the editor | R-HB-3 |
| `History` log, Git Export | Hard to read, missing on Modul | Created / changed by, only | R-GE-4 |
| Draft PDF holds all Module | `checked` changes nothing | Draft PDF = `checked` + `published` | R-RP-9 |
| `draft=1` on public scripts | Unreleased data visible without login | Drafts need a login | R-PU-2 |

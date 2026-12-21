# Screen Mapping

* Every new screen (with its mockup), the old screen(s) it replaces ([Old System: All Screens](20-old-handbook-system-all-screens.md)) and who sees what
* Roles: [Roles & Permissions](00c-roles-and-permissions.md)
* "new" = the old system had nothing like it
* **Who:**
   * **Dean** = role `dean_of_studies`
   * **Lecturer** = logged in, assigned to at least one description (no role)
   * **Other** = logged in, no role and no assignment (incl. MaMpf admins: no handbook rights)
   * **Public** = not logged in
* **Marks:** ✓ = sees / may do · R = sees, read‑only · `own` = only descriptions assigned to them · `own·draft` = assigned **and** not `published` · `pub` = published content only · – = hidden · ⚑ = open

```admonish note "Dean‑only screens"
* Tables of "Dean only" screens have only the old column
* Everyone else: no menu entry; the URL gives "not allowed", or the login page when not logged in
```

## Screens and mockups

* Clickable HTML mockups of every screen; start page: [All screens](../../mockups/modulhandbuch/index.html)
* **Log in as** (mockup header): act as a mock user (Dean of Studies, assigned lecturer, other user, not logged in)
   * kept across pages
   * what each one sees: [`permissions.json`](../../mock_data/modulhandbuch/permissions.json)
* Data: from the old system ([mock data](../../mock_data/modulhandbuch/README.md)); people's names are made up
* **Changes** (save, add, delete, status): shown on every mockup page until the browser tab is closed
   * kept in the tab's `sessionStorage`, never written to the JSON files
   * **Screens → Reset mock data**: back to the original data
   * not yet: public pages and the import report use their own fixed data

| New screen (mockup) | What | Old screen(s) | Who |
|---|---|---|---|
| Navigation (app header) | – | tab bar | all (differs per role) |
| [Handbooks list](../../mockups/modulhandbuch/handbooks-list.html) | All handbooks (series × term), filters; *New handbook*, *Prepare a term*, *Check the new term* | selector *Modulhandbuch → Semester*; Semester → `copy to next Semester`; Output (Latex) | Dean |
| [Handbook editor](../../mockups/modulhandbuch/handbook-editor.html) | One handbook: intro block, sections and entries (drag, move, remove, add via find‑or‑create), side panel, check render, export, public link ⚑ | ZusammenstellungListe; GruppierungListe → Edit; LatexElementeListe → Intro; Output (Latex) | Dean |
| [LaTeX layouts](../../mockups/modulhandbuch/master-data-layouts.html) | Reusable layouts (old Header): list, edit source, duplicate, set default, delete if unused | LatexElementeListe → Header | Dean |
| [Descriptions list](../../mockups/modulhandbuch/descriptions-list.html) | All descriptions of a term (or all terms): filters, status chips, columns, bulk status, delete (one at a time), CSV, *New description* | Course (Liste); StudDekanin → ModulListe; Dozent → CourseListe | Dean, Lecturer |
| [Description edit](../../mockups/modulhandbuch/description-edit.html) | One description: all fields, preview, status, "Used in", last changed | StudDekanin → ModulListe → Edit; Dozent edit | Dean, Lecturer |
| [Curriculum modules](../../mockups/modulhandbuch/master-data-modules.html) | Term‑independent modules (code + internal title): search, filters, create (also from an empty search) | Course → Code; StudDekanin → CodeList | Dean |
| [Curriculum module detail](../../mockups/modulhandbuch/curriculum-module-detail.html) | Locked code, deactivate / reactivate, descriptions per term | Code → Edit | Dean |
| [Study programs](../../mockups/modulhandbuch/master-data-programs.html) | Series (program + PO), PO and expiry visible, expired filter, create | ModulhandbuchListe | Dean |
| [Study program detail](../../mockups/modulhandbuch/study-program-detail.html) | Expire date, short name warning, handbooks per term | ModulhandbuchListe → Edit | Dean |
| [Public handbook](../../mockups/modulhandbuch/public-handbook.html) ⚑ | Handbook without login: term selector, about, contents, official PDF (open: [Public Pages](19-public-pages.md)) | Output_Html: `web_(page_)display_toc.php`; PDF | all |
| [Public module](../../mockups/modulhandbuch/public-module.html) ⚑ | One published description (open: [Public Pages](19-public-pages.md)) | Output_Html: `web_(page_)display_course.php`, `json_course.php`; Dozent → pdf | all |
| [Import report](../../mockups/modulhandbuch/import-report.html) | Result of the import: counts, flagged records by reason, resolve / repeat | new (migration) | Dean |

* No new screen (dropped or moved to the host system): Fachgebiet, Course Cycle, Course Source, LSF‑Sortierung, Git → Export, Abfragen, Semester list (→ MaMpf `Term`).

### Handbooks list (Dean only)

| Item | Old |
|---|---|
| Filters term, program, expired programs | selector *Modulhandbuch → Semester* |
| Columns series (with PO, expiry), term, language, issue date, module count, created / checked / published bar, last changed | new |
| Row: Open (→ editor) | ZusammenstellungListe |
| Row: PDF All / Checked / Official | Modulhandbuch → Draft PDF / PDF |
| Row: Public page ⚑ | Output_Html TOC |
| Row: Clone to another term (same series) | Semester → `copy to next Semester` (whole semester only) |
| Row: Delete (after confirmation) | new (old: delete Gruppierungen one by one) |
| New handbook (clone from an earlier term of the same series / start empty); expired series not offered | new (old: came from the semester copy) |
| Prepare a term (+ result table, link "Review descriptions"); expired series not offered | Semester → `copy to next Semester` |
| Check the new term: read‑only list of inactive / empty entries, each linked to the editor | new |

### Handbook editor (Dean only)

| Item | Old |
|---|---|
| Header: series, term, language, issue date, module counts | Zusammenstellung header ("Informatik BSc 100% - 2026 SoSe - de") |
| Status filter, collapse all | new |
| Sections: add, insert below, edit (title with suggestions from an enum in code, heading), delete, reorder | Gruppierung `Neu` / edit / copy / delete‑if‑empty; order by `Kurz` prefix |
| Entries: reorder (drag), move to section, remove from handbook | position field, `Delete` |
| Add module (find‑or‑create): add existing description, copy from earlier term, add empty, create curriculum module, show inactive | Zusammenstellung `ADD`; Modul `Neu` / `copy`; Code `Neu` |
| Side panel: quick edit of the description, save, open full page, module PDF | Modul edit; PDF per module |
| Intro block (edit, preview); title / issue date in the header | LatexElementeListe → Intro |
| Check render | `Check PDF generation of all modules` |
| Export: PDF All / Checked / Official; source `.tex` / `.typ` (same three filters) | Draft PDF, PDF, Output (Latex) |
| Public link (page / embed / JSON) ⚑ | Output_Html docs |
| Clone to another term (same series) | `copy to next Semester` |
| Delete handbook (after confirmation) | new |

### Handbook intro (Dean only)

Part of the handbook editor (old separate screen: LatexElementeListe).

| Item | Old |
|---|---|
| Intro LaTeX (title page, TOC, Präambel, Studienverlaufspläne, opening chapters), preview | Latex Element Intro |
| Title, issue date (management; set by hand, kept by cloning), language | Modulhandbuch `Name`, `Default Sprache` |
| LaTeX layout: picked in the editor header; managed in master data | Latex Element Header |

### Descriptions list

| Item | Old | Dean | Lecturer | Other | Public |
|---|---|---|---|---|---|
| Page | Course (Liste), ModulListe, Dozent CourseListe | ✓ all | `own` (*My descriptions*) | – | – |
| Filters search, term, subject area, teaching language | Semester, Fachgebiet, Sprache | ✓ | ✓ | – | – |
| Filter program (= used in a handbook of that program) | Modulhandbuch selector | ✓ | ✓ | – | – |
| Filters Source (*new* / *copied*), Changed since creation (*yes* / *no*); old Quelle for imported records | `Quelle` (StudDekanin) | ✓ | ✓ | – | – |
| Filter "in no handbook" | `[n]` column | ✓ | ✓ | – | – |
| Status chips with counts | new | ✓ | ✓ | – | – |
| Column chooser | `Ansicht`, `Extra Feld 1–4` | ✓ | ✓ | – | – |
| Columns code, name, term, teaching language, status, last changed, ECTS, LV‑Nr., subject area, lecturers, cycle | Code, Name, Semester, Fachgebiet | ✓ | ✓ | – | – |
| Column used in (handbook count, program names) | `[n]` | ✓ | ✓ | – | – |
| Columns source, changed, old Quelle | `Quelle` | ✓ | ✓ | – | – |
| Column responsible | `Dozent (intern)` | ✓ | ✓ | – | – |
| Row: Open | `edit` | ✓ | `own` (read‑only if published) | – | – |
| Row: PDF | `pdf` | ✓ | `own` | – | – |
| Row: Public page ⚑ | Output_Html | ✓ | `own` + `pub` | – | – |
| Row: Delete (only if in no handbook) | `delete` (Course / Dozent: if unused; StudDekanin: always) | ✓ | – | – | – |
| Select rows, bulk *Set status* | Freigabe (not visible in PDFs) | ✓ | – | – | – |
| CSV | Abfragen (Excel export) | ✓ | ✓ (own rows) | – | – |
| New description (module + term; empty or copied from an earlier term) | `Neu` (all three tabs) | ✓ | – | – | – |

### Description edit

| Item | Old | Dean | Lecturer | Other | Public |
|---|---|---|---|---|---|
| Page | ModulListe → Edit, Dozent edit | ✓ | `own` | – | – |
| Header: code · name, status, term, subject area, "copied from" | form head | ✓ | ✓ | – | – |
| Previous / next | new | ✓ all of the term | ✓ within `own` | – | – |
| PDF | `pdf` | ✓ | ✓ | – | – |
| General fields (name, teaching language, LV‑Nr., ECTS, lecturers, duration, cycle, format, workload, usability, exam scheme) | head + DE/EN pairs | ✓ | `own·draft`, else R | – | – |
| Content fields (learning goals, topics, prerequisites, exam modalities, credit award, literature) | DE/EN pairs | ✓ | `own·draft`, else R | – | – |
| Save | Speichern | ✓ | `own·draft` | – | – |
| Internal: responsible (select) | `Dozent (intern)` | ✓ | R | – | – |
| Internal: remarks | `Bemerkungen` | ✓ | R | – | – |
| Preview as printed | Dozent → pdf layout | ✓ | ✓ | – | – |
| Status buttons `created` / `checked` / `published` | Freigabe (not visible) | ✓ | R (pill only) ⚑ | – | – |
| Banner and panel "Used in": handbook names | `[n]` | ✓ with links to editor | R, no links | – | – |
| Banner "in no handbook, can be deleted" | `delete` if unused | ✓ | – | – | – |
| Details: module (link to curriculum module) | `Kürzel / Code` | ✓ | R, no link | – | – |
| Details: copied from, other terms | new | ✓ | only to `own` descriptions | – | – |
| Details: responsible, created / changed (who, when) | `Erstellt` / `Geändert` | ✓ | ✓ | – | – |

### Curriculum modules (Dean only)

| Item | Old |
|---|---|
| List: code, internal title (else name of the newest description), subject area, active, counts; search; filters subject area, active / inactive | Code list (Kurz, Name, Fachgebiet, Info, `tst_change`) |
| Row: Open | `edit` |
| Row: Delete (only if no descriptions) | `delete` / `[n]` |
| CSV | Abfragen |
| New module (also from an empty search) | `Neu` |
| – | `copy`: dropped |

### Curriculum module detail (Dean only)

| Item | Old |
|---|---|
| Edit sort key, internal title, subject area, info; save | Code → Edit: `Kurz`, `Fachgebiet`, `Info` (title was typed into `Info`) |
| Code (locked once it has descriptions) | `Kurz` / `Name` |
| Deactivate / reactivate | new (old: note in `Info`, e.g. "nicht mehr im MHB") |
| Delete (only if no descriptions) | `delete` / `[n]` |
| Descriptions per term (links to description edit) | Course (Liste) filtered by Code |
| Details: created / last changed | `tst_create` / `tst_change` |

### Study programs (Dean only)

| Item | Old |
|---|---|
| List: name with PO, short name, language, expires (badge when expired), handbook count; filters language, expired | ModulhandbuchListe: Kurz, Name, L, Info, Expire, `[n]` |
| Row: Open, Handbooks | `edit`; selector on other screens |
| Row: Delete (only if no handbooks) | `delete` / `[n]` |
| New program | `Neu` |

### Study program detail (Dean only)

| Item | Old |
|---|---|
| Edit name, short name (warning: public URLs change), default language, info; save | Modulhandbuch → Edit: `Name`, `Kurz`, `Default Sprache`, `Info` |
| Expires on, clear | `Expire Date` |
| Delete | `delete` / `[n]` |
| Handbooks per term (links to editor) | new |
| Public URL | Output_Html `id_modulhandbuch` |
| Created / last changed | `tst_create` / `tst_change` |

### LaTeX layouts (Dean only)

| Item | Old |
|---|---|
| List: name (★ default), used by, notes, last changed | LatexElementeListe (Header rows, one per handbook and semester) |
| Edit name, notes, source; save | Latex Element Header → Edit: `Latex Source`, `Info` |
| New, Duplicate | `Neu`, `copy` |
| Set as default | new |
| Delete (only if unused) | `delete` |
| Used-by warning, list of handbooks | new |

### Public handbook

| Item | Old | Dean | Lecturer | Other | Public |
|---|---|---|---|---|---|
| Page of a handbook (what makes it public: ⚑ [Public Pages](19-public-pages.md)) | `web_(page_)display_toc.php` | ✓ | ✓ | ✓ | ✓ |
| Term selector | `semester` param | ✓ | ✓ | ✓ | ✓ |
| About (intro), contents with links to modules | TOC | ✓ | ✓ | ✓ | ✓ |
| Official PDF | PDF | ✓ | ✓ | ✓ | ✓ |
| Draft preview of the whole handbook (all modules incl. unreleased) | `draft=1` on the TOC (open to anyone) | ✓ | – ⚑ | – ⚑ | – ⚑ |

### Public module

| Item | Old | Dean | Lecturer | Other | Public |
|---|---|---|---|---|---|
| Page of a published description | `web_(page_)display_course.php` | ✓ | ✓ | ✓ | ✓ |
| Term selector, PDF, "Listed in" (handbooks) | `pdf`, `semester` param | ✓ | ✓ | ✓ | ✓ |
| JSON / embed | `json_course.php`, `web_display_course.php` | ✓ | ✓ | ✓ | ✓ |
| Draft preview of an unpublished description | `draft=1` (open to anyone) | ✓ | – (uses Preview / PDF in description edit) | – ⚑ | – ⚑ |

### Import report (Dean only)

Migration is not designed yet; Dean only until then.

| Item | Old |
|---|---|
| Run selector, record counts, CSV | new |
| Flagged records by reason; filters term, state | new (data quality, see [Old system](20-old-handbook-system-all-screens.md#course--code)) |
| Open record, mark resolved, "repeat after final import" + note | new |

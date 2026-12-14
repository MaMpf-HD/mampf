# Roles & Permissions

```admonish info "Single source for roles"
This is the **only** place where roles are named. Flow and screen docs describe actions ("release", "edit text", …) and link here; they do not say who may do them.
```

## One role, one assignment

Access is decided by **two different checks**:

| Check | How | Old tab(s) | Who |
|---|---|---|---|
| **Role** `dean_of_studies` | user has the role (granted by an admin) | StudDekanin, Course, Modulhandbuch, Output | Studiendekan/in (Dean of Studies) and the staff working for them |
| **Assignment** (no role) | `module_edition.responsible_user_id == current_user.id` | Dozent | Any logged‑in user assigned to a description, usually its lecturer |
| Public (no check) | no login | Output → Html (scripts) | Anyone; published content only |

- **`dean_of_studies`** is the only role in the handbook. It runs everything: base data, module descriptions, handbooks, release, term preparation, export.
- **"Lecturer" is not a role.** Nobody grants it and nothing stores it. It is just the word for "the user assigned to this description". The check is a user id match on one `ModuleEdition`, so the same user can be assigned to IAD and not to IPK. An assigned user only **edits the text** of that description: no create, no delete, no release.
- **Scope:** the role is faculty‑wide (one faculty uses the handbook). Limiting it to a subject area or study program later needs a scope table; nothing in the current design blocks that.

```admonish tip "Rule of thumb for flow and screen docs"
Write "the Dean of Studies" for role‑based actions and "the assigned lecturer" for assignment‑based ones. Never write `lecturer` as if it were a role.
```

## Why one role is enough

We do not know the people behind the old system. We only know its **tabs**. The old framework grants access **per tab** (Abfragen → Info: "The user must have access to the module"), which is why the same screens appear in several tabs. The tab Info texts (see [Old system: all screens](20-old-handbook-system-all-screens.md)) give the picture:

| Old tab | Info text (translated) | Read as |
|---|---|---|
| StudDekanin | Codes are maintained, modules are maintained, modules are released. | Dean of Studies |
| Course | Module data is maintained. | Same work as StudDekanin → Dean of Studies |
| Modulhandbuch | Handbooks and their groupings are created, modules are assigned to groupings, LaTeX elements are maintained. | Building the handbook from the Dean's data → Dean of Studies |
| Output | Generates data for web and PDF output. | Final step of the handbook → Dean of Studies |
| Dozent | New modules can be created and modules corrected. | Lecturer |
| Output → Html | "Module data must be released by the Dean of Studies after it has been entered." | Release is the Dean's step |

- **Course, StudDekanin, Modulhandbuch, Output** all serve one job: maintain the central data, assemble the handbook, and release and output it. They are copies of the same screens for the same people, so they become one role.
- **Dozent:** the Dozent list shows module descriptions that already exist in the semester. They are created centrally (by semester copy or by the Dean of Studies) and then **show up** in the lecturer's list. The lecturer corrects them; `edit` appears only on some rows. This is a per‑record right, not a tab‑wide one, so it becomes the **assignment** check, not a role. The old Info text also says "create new modules", but in the new system a new description is created by the Dean of Studies (see [Changes against the old system](#changes-against-the-old-system)).
- **Git, Abfragen:** dropped, so they need no role.
- **Viewer** (read‑only logged‑in user, e.g. Prüfungsamt, Studienberatung): dropped (decided). Read access to published content is covered by the public pages. Drafts are seen by the Dean of Studies, and by the assigned lecturer for their own descriptions (Preview / PDF in description edit).

One person can hold both roles.

---

## Actions → roles

✓ = allowed, – = not allowed. The last column is the assignment check, not a role.

| Action (new system) | Old tab(s) | Role `dean_of_studies` | Assigned lecturer |
|---|---|---|---|
| Create / edit `CurriculumModule` (old Code) | Course, StudDekanin | ✓ | – |
| Create / edit / expire `StudyProgram` (old Modulhandbuch) | Course, Modulhandbuch | ✓ | – |
| Prepare a term / clone (old "copy to next Semester") | Course, StudDekanin | ✓ | – |
| `Handbook`: create, edit intro and title / issue date (old Latex Element Intro) | Modulhandbuch | ✓ | – |
| Create / edit / delete `LatexLayout`, pick one per handbook (old Latex Element Header) | Modulhandbuch | ✓ | – |
| `Section`s (old Gruppierung) | Course, Modulhandbuch | ✓ | – |
| `SectionEntry`: add / remove / order modules (old Zusammenstellung) | Course, Modulhandbuch, Output | ✓ | – |
| Create a `ModuleEdition` (old Modul `Neu`, incl. "add module" find‑or‑create) | Course, StudDekanin, Dozent | ✓ | – |
| Assign a lecturer to a `ModuleEdition` (`responsible_user_id`) | none (new) | ✓ | – |
| Edit `ModuleEdition` text | Course, StudDekanin, Dozent | ✓ all | ✓ if not `published` |
| Set status `created` / `checked` | none visible | ✓ | – |
| Set / remove `published` (Freigabe) | StudDekanin | ✓ | – |
| Delete a `ModuleEdition` (only when in no handbook) | Course, StudDekanin, Dozent | ✓ | – |
| Descriptions list (all terms, all modules, source filter) | Course, StudDekanin | ✓ | "My descriptions" only |
| Draft PDF, official PDF, check render of a handbook | Modulhandbuch | ✓ | – |
| Publish / unpublish a `Handbook` | none (new) | ✓ | – |
| Single module PDF | all tabs | ✓ | ✓ |
| See who changed a record last | edit forms (`Erstellt` / `Geändert`) | ✓ | ✓ |
| Public handbook / module pages (published only) | Output → Html | anyone | anyone |

Outside the handbook:
- Creating a `Term` (old Semester) is done in MaMpf's term management by MaMpf admins; the Dean of Studies is one.
- Granting the `dean_of_studies` role is done by an admin of the host system. Assigning lecturers is done by the Dean of Studies, per description.

Dropped (no role needed): lookup tables Fachgebiet / Course Cycle / Course Source, LSF‑Sortierung, Git Export, Abfragen.

```admonish note "Decided: assigned lecturer edits only unreleased descriptions"
In the old Dozent list, `edit` appears only on some rows (SoSe 2026: IAML, IFML, MD1, MLC*, MLS*, MM*, SC* …), which look like modules **not released yet**. So: a user can edit a description only if it is **assigned to them** (`responsible_user_id`) **and** not `published`. After release, changes go through the Dean of Studies. Lecturers do not set the status; the Dean does.
```

## Changes against the old system

- **Lecturers do not create or delete** (decided for v1). The old Dozent tab had `Neu`, `copy` and (on some rows) `delete`, and Course Source has "03 erstellt durch Dozent", so lecturers did create descriptions at least sometimes. In the new system the Dean of Studies creates every description (or it comes from cloning) and assigns it; the lecturer fills in or corrects the text. If the staff need it later: lecturers create a description for an existing module and term (they become responsible, status `created`); `created_by_id` already records it.
- **One responsible per description** (decided): `responsible_user_id` is a single user, as the old `Dozent (intern)`. Set by the Dean in description edit; copied by cloning.
- **No "delete even when used".** The old StudDekanin list could delete any Modul. In the new system a `ModuleEdition` that a `Handbook` still uses cannot be deleted; remove the entry first.
- **No draft hole.** Old `draft=1` showed unreleased modules to anyone. Drafts now need a login: the Dean of Studies, or the assigned lecturer for their own description (Preview / PDF in description edit). Draft of a whole handbook: Dean of Studies only.
- **No per‑tab copies.** One screen per thing; the role decides which actions are shown.
- **Scope:** lecturer editing may come after the first version. Until then the Dean of Studies enters the texts.

---

## Rights per screen

This is the "Actions → roles" table broken down per screen ([Mockups](mockups-index.md)). Each item names the old screen it comes from (tab → screen, see [Old system: all screens](20-old-handbook-system-all-screens.md)). "new" = the old system had nothing like it.

**Who:**

- **Dean** = role `dean_of_studies`
- **Lecturer** = logged in, assigned to at least one description (no role)
- **Other** = logged in, no role and no assignment
- **Public** = not logged in

**Marks:** ✓ = sees / may do · R = sees, read‑only · `own` = only descriptions assigned to them · `own·draft` = assigned to them **and** not `published` · `pub` = published content only · – = hidden

```admonish note "Dean‑only screens"
Most screens are for the Dean of Studies only. For these, the table has only the old screen column. Everyone else gets no menu entry. Opening the URL gives "not allowed", or the login page when not logged in.
```

### Old screens → new screens

| New screen | Old screen(s) | Who |
|---|---|---|
| Navigation (app header) | tab bar | all (differs per role) |
| [Handbooks list](../../mockups/modulhandbuch/handbooks-list.html) | Modulhandbuch / Course: selector *Modulhandbuch → Semester*; Semester → `copy to next Semester`; Output (Latex) overview | Dean |
| [Handbook editor](../../mockups/modulhandbuch/handbook-editor.html) | ZusammenstellungListe (Course, Modulhandbuch, Output); GruppierungListe → Edit; Output (Latex) | Dean |
| Handbook intro: block in the [Handbook editor](../../mockups/modulhandbuch/handbook-editor.html) | LatexElementeListe / LatexLayoutListe → Edit (Intro) | Dean |
| [LaTeX layouts](../../mockups/modulhandbuch/master-data-layouts.html) (master data) | LatexElementeListe → Edit (Header) | Dean |
| [Descriptions list](../../mockups/modulhandbuch/descriptions-list.html) | Course (Liste); StudDekanin → ModulListe; Dozent → CourseListe | Dean, Lecturer |
| [Description edit](../../mockups/modulhandbuch/description-edit.html) | StudDekanin → ModulListe → Edit; Dozent edit (form not in PDFs) | Dean, Lecturer |
| [Curriculum modules](../../mockups/modulhandbuch/master-data-modules.html) | Course → Code; StudDekanin → CodeList | Dean |
| [Curriculum module detail](../../mockups/modulhandbuch/curriculum-module-detail.html) | Code → Edit | Dean |
| [Study programs](../../mockups/modulhandbuch/master-data-programs.html) | ModulhandbuchListe (Course, Modulhandbuch) | Dean |
| [Study program detail](../../mockups/modulhandbuch/study-program-detail.html) | ModulhandbuchListe → Edit | Dean |
| [Public handbook](../../mockups/modulhandbuch/public-handbook.html) | Output_Html: `web_(page_)display_toc.php`; PDF | all |
| [Public module](../../mockups/modulhandbuch/public-module.html) | Output_Html: `web_(page_)display_course.php`, `json_course.php`; Dozent → pdf | all |
| [Import report](../../mockups/modulhandbuch/import-report.html) | new (migration) | Dean |

No new screen (dropped or moved to the host system): Fachgebiet, Course Cycle, Course Source, LSF‑Sortierung, Git → Export, Abfragen, Semester list (→ MaMpf `Term`).


refer to [Screen mapping](../21-screen-mapping.md)



### Some different in action permission in comparison to original system


| Item | Old tab allowed | New | Kind |
|---|---|---|---|
| **Lecturer:** which descriptions are listed | Dozent CourseListe listed **all** Module of the semester, with `pdf` on every row | only `own` | changed (decided) |
| **Lecturer:** PDF of other descriptions | `pdf` on every row | only `own`; others via the public page if published | changed (decided) |
| **Lecturer:** which rows can be edited | `edit` only on some rows | `own·draft` | decided (see above) |
| **Lecturer:** fields in the edit form | all fields of the Modul form (form itself not in the PDFs) | all fields incl. remarks; responsible read‑only (assigning is the Dean's job); status not editable (was not in the form either) | same (decided) |
| **Lecturer:** filters source / program, columns source / responsible / used in | Dozent: Semester, Fachgebiet, Sprache; `[n]` column | shown | changed (decided) |
| **Lecturer:** `Neu`, `copy`, `delete` | yes (`delete` only on some unused rows) | no | changed (decided, see [Changes](#changes-against-the-old-system)) |
| **Lecturer:** handbooks, codes, Freigabe | no | no | same |
| **Dean:** delete a description used in a handbook | StudDekanin: `delete` on every row | only if in no handbook | changed (decided) |
| **Dean:** set status / Freigabe | StudDekanin (per Info text), no button visible | status buttons, bulk *Set status* | unknown where ⚑ (To Verify §2) |
| **Dean:** `copy` of a Code / Modul / Gruppierung | yes | dropped; replaced by *New description* "copy from earlier term" and cloning | changed |
| **Dean:** lookups, LSF, Git, Abfragen, Semester | Course / StudDekanin / Git / Abfragen | dropped or in the host system | changed (decided) |
| **Public:** unreleased descriptions | `draft=1`, no login, module and TOC | never public; drafts Dean only (lecturer: own description) | changed (decided) |
| **Other logged‑in:** anything | the old framework gives access per tab, so no tab = nothing | nothing beyond the public pages | same |


Decided:

1. Management screens need the role or an assignment.
2. **Lecturers see descriptions, not handbooks.** They only edit the content of their own descriptions. They see which handbooks use their description (names + status, program filter), but cannot open a handbook: no handbook screens, no draft PDFs.
3. **Lecturers see and edit everything of their own description** (as the old Dozent form): 
  * Responsible and source are read‑only, 
  * status is set by the Dean
5. **New description on the descriptions list**, as the old `Neu`: the Dean picks module + term and starts empty or from an earlier term. The description is in no handbook until added there. *Add module* in the handbook editor and cloning still create descriptions too.
6. **Drafts:** the draft PDF of a handbook is for the Dean only.
7. **Public pages** (handbook and module): published content only, for everyone, no login. Drafts are never public (old `draft=1` dropped). The page design itself is still open (see [To Verify](pending-thing-need-to-verify.md) §9).

Still open ⚑:

4. **Import report:** Dean of Studies only (migration not designed yet).

---

## Old system: tab → actions

**Course** (→ `dean_of_studies`)
- Codes: create, edit, copy, delete (only unused)
- Lookups: Fachgebiet, Course Cycle, Course Source
- Semester: create, edit, **copy to next Semester**
- Modulhandbuch: create, edit (without Default Sprache)
- Gruppierung: create, edit (reduced form: no Latex Intro/Extro, no Vorsemester), PDF per Gruppierung
- Zusammenstellung: add / remove modules (no positions)
- Module: list over **all semesters**, edit, copy, delete (only unused), PDF
- Widest view, but its copies lack the newer features (Default Sprache, Latex Intro/Extro, positions, Draft PDF): more an overview than a working tab.

**Modulhandbuch** (→ `dean_of_studies`)
- Modulhandbuch: create, edit (with Default Sprache)
- Gruppierung: full form (Latex Intro/Extro, heading level, Vorsemester)
- Zusammenstellung: add / remove, **set positions**
- Latex Elemente: Header / Intro / Footer
- **Draft PDF / PDF** of the whole handbook, **Check PDF generation of all modules**

**StudDekanin** (→ `dean_of_studies`)
- Codes: create, edit, copy, delete (only unused)
- Module: list per semester with **Quelle** and **Extra Feld** filters, edit, copy, **delete even when used**, PDF
- **Freigabe** (per the Info page; the button isn't visible in the PDFs)
- LSF‑Sortierung
- Semester: incl. copy to next Semester

**Output** (→ `dean_of_studies`)
- Generate LaTeX of a handbook, docs of the public HTML / JSON scripts.
- Can also add / remove modules from handbooks (probably a leftover from copying the screen).

**Dozent** (→ assigned lecturer: `responsible_user_id`, no role)
- Module: list per semester, `Neu`, edit (**only some rows**), copy, delete (only unused), PDF
- No Codes, no handbooks, no Freigabe
- New system: only their own descriptions; edit all fields (not responsible / status); no `Neu`, `copy`, `delete`

**Git / Abfragen** (dropped)
- Git dump of the LaTeX records; raw SQL queries.

**Public (no login)**
- HTML/JSON of released modules and handbook TOCs; `draft=1` shows unreleased ones to anyone.

---

## Open questions

See [To Verify → Roles](pending-thing-need-to-verify.md#1-roles).

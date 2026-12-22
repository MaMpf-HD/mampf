# Roles & Permissions

```admonish info "Single source for roles"
* The **only** place where roles are named
* Flow and screen docs describe actions ("release", "edit text", …) and link here; they do not say who may do them
* Rights per screen: [Screen Mapping](21-screen-mapping.md)
```

## One role, one assignment

| Check | How | Old tab(s) | Who |
|---|---|---|---|
| **Role** `dean_of_studies` | new boolean flag on MaMpf `User`, like `admin` / `deans_office`; set by a MaMpf admin in Support → Users | StudDekanin, Course, Modulhandbuch, Output | Studiendekan/in (Dean of Studies) and the staff working for them |
| **Assignment** (no role) | `module_edition.responsible_user_id == current_user.id` | Dozent | Any logged‑in user assigned to a description, usually its lecturer |
| Public (no check) | no login | Output → Html (scripts) | Anyone; published content only |
| MaMpf admin (no handbook right) | existing `admin` flag | – | Technical only: sets the `dean_of_studies` flag, manages `Term`s |

* **`dean_of_studies`**: the only role
   * runs everything: base data, descriptions, handbooks, release, term preparation, export
   * **release right** (set / remove `published`, old Freigabe): part of this role; named separately because other docs refer to it
   * assigns the lecturer of a description: any MaMpf user, the Dean included
* **"Lecturer" is not a role**
   * nobody grants it, nothing stores it: the user assigned to one description
   * per description: the same user can be assigned to IAD and not to IPK
   * may: edit the text of that description, only while not `published`
   * may not: create, delete, set status, edit internal remarks (read‑only)
* **MaMpf's role system**: suggested implementation with a `HandbookAbility`
* **MaMpf admins**: no handbook rights, no override of the Dean; content is the Dean's alone
   * existing `deans_office` flag (Dekanat: read‑only overview of all lectures of a term): a different group, not reused (⚑ [To Verify](pending-thing-need-to-verify.md#1-roles))
* **Scope**: faculty‑wide
   * limiting to a subject area or program later needs a scope table; nothing blocks that

```admonish tip "Rule of thumb for flow and screen docs"
* Role‑based actions: "the Dean of Studies"
* Assignment‑based actions: "the assigned lecturer"
* Never write `lecturer` as if it were a role
```

## Why one role is enough

* We only know the old system's **tabs**, not the people; access is granted per tab ([Old Handbook System](00b-old-handbook-overview.md))
* **Course, StudDekanin, Modulhandbuch, Output** → one role
   * one job: maintain the central data, assemble the handbook, release and output it
   * copies of the same screens for the same people
* **Dozent** → the assignment check
   * lists descriptions that already exist in the semester (semester copy or the Dean)
   * `edit` only on some rows = a per‑record right
* **Git, Abfragen**: dropped, no role needed
* **Viewer** (read‑only logged‑in user, e.g. Prüfungsamt): dropped
   * published content: public pages
   * drafts: the Dean; the assigned lecturer for their own description

## Actions → roles

* Marks: ✓ = allowed, – = not allowed
* Last column: the assignment check, not a role

| Action | Old tab(s) | `dean_of_studies` | Assigned lecturer |
|---|---|---|---|
| Create / edit `CurriculumModule` (old Code) | Course, StudDekanin | ✓ | – |
| Create / edit / expire `HandbookSeries` (old Modulhandbuch) | Course, Modulhandbuch | ✓ | – |
| Prepare a term / clone (old "copy to next Semester") | Course, StudDekanin | ✓ | – |
| `Handbook`: create, edit intro, title / issue date (old Latex Element Intro) | Modulhandbuch | ✓ | – |
| `LatexLayout`: create / edit / delete, pick per handbook (old Header) | Modulhandbuch | ✓ | – |
| `Section`s (old Gruppierung) | Course, Modulhandbuch | ✓ | – |
| `SectionEntry`: add / remove / order (old Zusammenstellung) | Course, Modulhandbuch, Output | ✓ | – |
| Create a `ModuleEdition` (old Modul `Neu`, incl. find‑or‑create) | Course, StudDekanin, Dozent | ✓ | – |
| Assign a lecturer (`responsible_user_id`) | none (new) | ✓ | – |
| Edit `ModuleEdition` text | Course, StudDekanin, Dozent | ✓ all | ✓ if not `published` |
| Edit internal remarks (old `Dozent (intern)`, `Bemerkungen`) | Course, StudDekanin, Dozent | ✓ | – (read‑only) |
| Set status `created` / `checked` | none visible | ✓ | – |
| Set / remove `published` (Freigabe, release right) | StudDekanin | ✓ | – |
| Delete a `ModuleEdition` (only when in no handbook, one at a time) | Course, StudDekanin, Dozent | ✓ | – |
| Descriptions list | Course, StudDekanin, Dozent | ✓ all | "My descriptions" only |
| CSV of the descriptions list | Abfragen (Excel export) | ✓ | ✓ own rows |
| Handbook PDFs (All, Checked, Official), source download (`.tex`, `.typ`), check render | Modulhandbuch, Output | ✓ | – |
| Single module PDF, preview | all tabs | ✓ | ✓ own |
| See who changed a record last | edit forms | ✓ | ✓ own |
| Import report | new | ✓ | – |
| Public handbook / module pages (published only), ⚑ if built ([Public Pages](19-public-pages.md)) | Output → Html | anyone | anyone |

* Outside the handbook (MaMpf admins, technical only):
   * `Term`s: MaMpf's term management
   * role flag: Support → Users

## Changes against the old system

| Item | Old | New |
|---|---|---|
| Lecturer: listed descriptions | Dozent list showed **all** Module of the semester, `pdf` on every row | only their own; others via the public page if published (⚑ if built) |
| Lecturer: editable rows | `edit` only on some rows, which look like **not released yet** (SoSe 2026: IAML, IFML, MD1, MLC*, MLS*, MM*, SC* …); no explicit rule seen ⚑ | assigned **and** not `published` (kept: a lecturer cannot edit a `published` description) |
| Lecturer: fields | all fields of the Modul form | all fields except internal remarks; responsible, status and internal remarks read‑only |
| Lecturer: sees handbooks | no | names of the handbooks using their description; cannot open a handbook or its PDFs |
| Lecturer: `Neu`, `copy`, `delete` | yes (Course Source "03 erstellt durch Dozent" exists) | no; the Dean creates every description (or cloning does) and assigns it |
| Responsible per description | free text `Dozent (intern)` | exactly one user (`responsible_user_id`), set by the Dean, copied by cloning |
| Dean: delete a used description | StudDekanin: `delete` on every row | only when in no handbook |
| Dean: set status / Freigabe | StudDekanin (per Info text), no button visible | status control, bulk *Set status* |
| `copy` of Code / Modul / Gruppierung | yes | dropped; *New description* "copy from earlier term" and cloning |
| New description | `Neu` in three tabs | *New description* on the descriptions list (Dean): module + term, empty or copied; in no handbook until added |
| Lookups, LSF, Git, Abfragen, Semester | Course / StudDekanin / Git / Abfragen | dropped or in the host system |
| Unreleased data | `draft=1`, no login | needs a login: Dean (handbook and module), assigned lecturer (own description in description edit) |
| Other logged‑in users | no tab = nothing | nothing beyond the public pages |

* Open points: [To Verify → Roles](pending-thing-need-to-verify.md#1-roles)

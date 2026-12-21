# Flows & Screens: History

* What the new system keeps about who created and changed a record

```admonish old "Old system"
A `History` text log per record, `tst_create` / `tst_change`, a Git export of the LaTeX records ([Old Handbook System](00b-old-handbook-overview.md#how-a-handbook-is-stored))
```

## Decision

```admonish decision "Four fields, no history"
* Staff only need the **final version of each `ModuleEdition` per term**
   * changes during a term do not matter
   * a correction replaces the old text; a PDF issued before it is simply outdated
* → keep only **who created a record, who changed it last, and when**
   * four fields; no change log, no extra model or table
```

| Field | Meaning |
|---|---|
| `created_at` | When the record was created (old `tst_create` / `Erstellt`) |
| `created_by_id` | MaMpf `User` who created it (old `tst_create` / `Erstellt`), nullable |
| `updated_at` | When it was last saved (old `tst_change` / `Geändert`) |
| `updated_by_id` | MaMpf `User` who saved it last (old `tst_change` / `Geändert`), nullable |

* Which models have them:

| Model | Fields | Why |
|---|---|---|
| `ModuleEdition` | all four | Lecturer or staff can edit; the Source / Changed since creation filters depend on it |
| `Handbook` | all four | Created by cloning or by hand; title page and structure change here |
| `CurriculumModule` | all four | Subject area, active and info apply to every term |
| `HandbookSeries` | all four | Expiry and short name (public URLs) affect live handbooks |
| `LatexLayout` | all four | One edit changes the PDF of every handbook using it |
| `Section`, `SectionEntry` | `created_at`, `updated_at`; a save also sets `updated_at` / `updated_by_id` of the `Handbook` | Edited only inside the handbook editor: "last changed" belongs to the handbook |

* Set by: the app, from the logged‑in user on save
* Cloning and import: `created_by_id` = the user who ran them; `updated_by_id` empty

## Screens

* Old `History` zone: no counterpart; no history or audit panel
* Detail / edit pages: one line "Created \<date> · \<name>, last changed \<date> · \<name>"
* Lists: may show **Last changed** (date, name)
   * descriptions: Source (*new* / *copied*, imported: old Quelle), Changed *yes* / *no* ([Descriptions List](15-descriptions-list.md) L3)
* "What changed this term?": filter Changed since creation; no stored history needed, each term has its own `ModuleEdition`

## Course Source

```admonish old "Old Quelle"
Mixed two questions: where a Modul came from (01 Admin, 02 Semester‑Copy, 03 erstellt durch Dozent) and whether it was changed since (04 geändert durch Dozent)
```

* New: two filters ([Descriptions List](15-descriptions-list.md) L3)
   * **Source**: the stored `source` column, set once at creation ([Module Editions](03-module-editions.md), box "Why a hidden source column")
      * new descriptions: *new* · *copied*
      * imported descriptions: the old Quelle as it was (01 Admin … 05 Test), not mapped
   * **Changed since creation**: *yes* · *no*, from the timestamps
* "Created by lecturer" no longer exists for new records (lecturers only edit; [Roles & Permissions](00c-roles-and-permissions.md))

## Migration

* See [Migration → History](23-migration.md#history)

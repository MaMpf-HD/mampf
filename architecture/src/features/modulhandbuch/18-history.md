# Flows & Screens: History

* What the new system keeps about who created and changed a record
* Old system: a `History` text log per record, `tst_create` / `tst_change`, a Git export of the LaTeX records ([Old Handbook System](00b-old-handbook-overview.md#how-a-handbook-is-stored))

## Decision

```admonish success "Decided: four fields, no history"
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
| `ModuleEdition` | all four | Lecturer or staff can edit; Course Source depends on it |
| `Handbook` | all four | Created by cloning or by hand; title page, publish and structure change here |
| `CurriculumModule` | all four | A rename changes every term that uses it |
| `HandbookSeries` | all four | Expiry and short name (public URLs) affect live handbooks |
| `LatexLayout` | all four | One edit changes the PDF of every handbook using it |
| `Section`, `SectionEntry` | `created_at`, `updated_at`; a save also sets `updated_at` / `updated_by_id` of the `Handbook` | Edited only inside the handbook editor: "last changed" belongs to the handbook |
| `HeadingSuggestion` | `created_at`, `updated_at` | Only offers titles; never changes an existing handbook |

* Set by: the app, from the logged‑in user on save
* Cloning and import: `created_by_id` = the user who ran them; `updated_by_id` empty

## Screens

* Old `History` zone: no counterpart; no history or audit panel
* Detail / edit pages: one line "Created <date> · <name>, last changed <date> · <name>"
* Lists: may show **Last changed** (date, name)
   * descriptions: "copied" if unchanged since cloning, "imported" after migration
* "What changed this term?": **Compare with <previous term>** ([D4](13-description-editing.md))
   * word diff against `cloned_from`
   * no stored history needed: each term has its own `ModuleEdition`

## Course Source

* Old Quelle: derived from the four fields and `cloned_from`

| Old Quelle | Derived |
|---|---|
| 02 Semester‑Copy | `cloned_from` set and `updated_at == created_at` (not edited since cloning) |
| 03 / 04 durch Dozent | `updated_by_id == responsible_user_id` |
| 01 Admin | otherwise |
| 05 Test | Not derived. Such Module are migrated like any other and listed in the import report ("old source 05 Test"), so the Dean can delete them |

* Descriptions list: filter by Course Source (e.g., "changed by lecturer")

## Migration

* See [Migration → History](23-migration.md#history)

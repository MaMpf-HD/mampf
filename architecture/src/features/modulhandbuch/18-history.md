# Flows & Screens: History

What the new system keeps about who created and changed a record.

## What the old system keeps

The old system keeps much more than we need:

- **`History` field** on most edit forms (Code, Modulhandbuch, Gruppierung, Latex Elemente, Semester): a read‑only text log, one block per save (`[time] user_id:[42]`, then `[field][new]: …` / `[field][old]: …`). It is a generic feature of the Portfolio framework (Abfragen → Info: "Hier kann verfolgt werden, welche Änderung an dem Datensatz vorgenommen worden sind"). The Modul form has no `History` field.
- **`tst_create` / `tst_change`** (`Erstellt` / `Geändert` on some forms): who created the record and who changed it last, with date and time.
- **Git → Export** (`Files erzeugen`): writes the LaTeX records (Header / Intro / Footer, Gruppierung intro / extro) to files for Git. Module texts are not included.

## Decision

```admonish success "Decided: four fields, no history"
The staff only need the **final version of each `ModuleEdition` per term**; changes made during a term do not matter. A correction replaces the old text; a PDF issued before it is simply outdated.

So the new system keeps only **who created a record, who changed it last, and when**: four fields, no change log, no extra model or table.
```

| Field | Meaning |
|---|---|
| `created_at` | When the record was created (old `tst_create` / `Erstellt`) |
| `created_by_id` | MaMpf `User` who created it (old `tst_create` / `Erstellt`), nullable |
| `updated_at` | When it was last saved (old `tst_change` / `Geändert`) |
| `updated_by_id` | MaMpf `User` who saved it last (old `tst_change` / `Geändert`), nullable |

Which models have them:

| Model | Fields | Why |
|---|---|---|
| `ModuleEdition` | all four | Lecturer or staff can edit; Course Source depends on it |
| `Handbook` | all four | Created by cloning or by hand; title page, publish and structure change here |
| `CurriculumModule` | all four | A rename changes every term that uses it |
| `StudyProgram` | all four | Expiry and short name (public URLs) affect live handbooks |
| `LatexLayout` | all four | One edit changes the PDF of every handbook using it |
| `Section`, `SectionEntry` | `created_at`, `updated_at`; a save also sets `updated_at` / `updated_by_id` of the `Handbook` | Edited only inside the handbook editor: "last changed" belongs to the handbook |
| `HeadingSuggestion` | `created_at`, `updated_at` | Only offers titles; never changes an existing handbook |

- Set by the app from the logged‑in user on save.
- Cloning and import set `created_by_id` to the user who ran them and leave `updated_by_id` empty.

## Screens

- **The old `History` zone has no counterpart.** No screen shows a history or audit panel.
- Where needed, detail / edit pages show the four fields as one line: "Created <date> · <name>, last changed <date> · <name>".
- Lists may show **Last changed** (date, name). Descriptions show "copied" if unchanged since cloning, "imported" after migration.
- "What changed this term?" for a description: **Compare with <previous term>** ([D4](13-description-editing.md)), a word diff against `cloned_from`. No stored history is needed for this: each term has its own `ModuleEdition`.

## Course Source

The old Quelle is derived from the four fields and `cloned_from`:

| Old Quelle | Derived |
|---|---|
| 02 Semester‑Copy | `cloned_from` set and `updated_at == created_at` (not edited since cloning) |
| 03 / 04 durch Dozent | `updated_by_id == responsible_user_id` |
| 01 Admin | otherwise |
| 05 Test | Not derived. Such Module are migrated like any other and listed in the import report ("old source 05 Test"), so the Dean can delete them |

Descriptions list: filter by Course Source (e.g., "changed by lecturer").

## Migration

| Old | New |
|---|---|
| `tst_create` / `tst_change` of Code, Modulhandbuch, Gruppierung | `created_at/by`, `updated_at/by` of `CurriculumModule`, `StudyProgram`; times only for `Section` |
| `Erstellt` / `Geändert` of Modul | `created_at/by`, `updated_at/by` of `ModuleEdition` |
| — (no old record) | `Handbook`: `created_at` = earliest `tst_create` of its Gruppierungen and Latex Elemente; `*_by` empty |
| `History` field | not migrated |
| Git → Export | dropped. Header → `LatexLayout` (database, with the four fields); Footer → template; Section intro / outro are normal fields; backup = database backups |

- User names (`[Nachname, Vorname]`) are matched to MaMpf users; no match → empty.
- `[X]` (no user, e.g. after the semester copy) → empty.
- `2001-01-01 00:00:00` in `tst_change` / `Geändert` means "never changed" → `updated_at = created_at`.

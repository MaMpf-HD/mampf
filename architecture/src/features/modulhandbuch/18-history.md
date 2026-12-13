# Flows & Screens: History

Who changed a record last, and what changed since the previous term. There is
**no change log**.

## Decision

```admonish success "Decided: only the final version per term"
The staff only need the **final version of each `ModuleEdition` per term**. Changes made during a term are not kept. If a published description is corrected later, the correction replaces the old text. A PDF issued before the fix is then simply outdated, and nobody needs to recreate it.
```

So:

- **No versioning gem, no `versions` table.**
- The history of a module across terms comes from the model itself. There is one `ModuleEdition` per (module, term), and `cloned_from` links it to the previous term's edition.
- "What changed this term?" = diff against `cloned_from` ([Description editing D4](13-description-editing.md)).

## Old system → new

| Old | What it was | New |
|---|---|---|
| `tst_create` / `tst_change`, `Erstellt` / `Geändert` | who created / last changed a record | `created_at` / `updated_at`; `created_by_id` / `updated_by_id` on `ModuleEdition` |
| `History` field (Code, Modulhandbuch, Gruppierung, Latex Elemente, Semester) | text column, one block per save: `[time] user_id:[42] [field][new]: …` | dropped, not migrated |
| No `History` on the Modul form | module texts had only "last changed" | same: only "last changed" |
| Git → Export (`Files erzeugen`) | writes the LaTeX records (Header / Intro / Footer, Gruppierung intro / extro) to files for Git. Module texts are not included | dropped: Header / Footer move into the export template (code, so in Git); intro / outro are normal fields; backup = database backups |

## What is stored

| Model | Fields |
|---|---|
| `ModuleEdition` | `created_at`, `updated_at`, `created_by_id`, `updated_by_id` (MaMpf `User`, nullable; old `Erstellt` / `Geändert` also name the user) |
| all other models | `created_at`, `updated_at` |

`updated_by_id` is needed for **Course Source** (old Quelle), derived as follows:

| Old Quelle | Derived |
|---|---|
| 02 Semester‑Copy | `cloned_from` set and `updated_at == created_at` (not edited since cloning) |
| 03 / 04 durch Dozent | `updated_by_id == responsible_user_id` |
| 01 Admin | otherwise |
| 05 Test | not migrated |

Cloning sets `created_by_id` to the user who ran it and leaves `updated_by_id` empty.

---

## Flows

**Hi1. See who changed it last**
- Detail / edit pages show "Created …, last changed <date> · <name>".
- Lists show **Last changed** (date, name). Descriptions show "copied" if unchanged since cloning, "imported" after migration.

**Hi2. See what changed this term**
- Description edit → **Compare with <previous term>** ([D4](13-description-editing.md)): word diff against `cloned_from`.
- Descriptions list: filter by Course Source (e.g., "changed by lecturer").

---

## Small Decisions

1. Status changes are not logged. The current status is all that counts.
2. Handbook structure changes (entries added / removed / moved) are not logged. Each term's `Handbook` is the final structure for that term.
3. Old `History` texts and the Git export files are not migrated.

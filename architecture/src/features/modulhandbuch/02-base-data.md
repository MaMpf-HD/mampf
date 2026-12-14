# Base Data: Study Programs, Curriculum Modules, Terms

```admonish question "What is 'Base data'?"
The verified, term‑independent master data (Stammdaten) of the handbook: `StudyProgram`, `CurriculumModule`, and `Term` (from MaMpf).

- **Common Examples:**
  * `StudyProgram`: "Informatik BSc 100%", "Informatik BSc 100% alt"
  * `CurriculumModule`: "IAD", "MA4"
  * `Term`: "WS 2026/27"
- Records that **are the same in every term**. Everything that can differ per term lives on [`ModuleEdition`](03-module-editions.md).
```

| Model | New? | Old system |
|-------|------|------------|
| `Handbook::StudyProgram` | new | Modulhandbuch (Liste / Edit) |
| `Handbook::CurriculumModule` | new | Code (Course → Code, StudDekanin → CodeList) |
| `Term` | **reused from MaMpf** | Semester |

## Problem Overview

- MaMpf `Course`/`Lecture` records are created by teachers and are not verified, so they cannot be the source of an official document.
- A study program exists in variants: degree, share, **and PO version** ("Informatik BSc 100%" vs. "Informatik BSc 100% alt", "Informatik Lehramt", "MSc DaCS"). Each variant has its own handbook.
- A module's printed name can change over time. Changing it must not rewrite handbooks of earlier terms.

## Solution Architecture

- **`StudyProgram` as plain records** with name, short name, default language and expire date. No degree/share enums: the old data (Lehramt, alt PO, DaCS, MLDS) does not fit them, and nothing uses them.
- **One `CurriculumModule` per module code.** It holds the identity (code, subject area, info), not the printed name. The printed name lives on `ModuleEdition`, in that `ModuleEdition`'s language.
- **`Term` reused from MaMpf**, no new table.

---

## Handbook::StudyProgram (ActiveRecord Model)

```admonish info "What it represents"
A study program variant (program + PO version) for which handbooks are written.
```

```admonish tip "Think of it as"
The cover page of a handbook: "Modulhandbuch Informatik BSc 100%".
```

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `name` | DB column | Full name (e.g., "Informatik BSc 100%") |
| `short_name` | DB column | Short name, unique (e.g., "Informatik BSc 100"); used in URLs |
| `default_language` | DB column (Enum) | `de`, `en`; default language of its handbooks |
| `expires_on` | DB column, nullable | After this date the program is not offered for new terms (old PO) |
| `info` | DB column | Free text (PO date, notes) |
| `created_by_id`, `updated_by_id` | DB column, nullable | MaMpf `User` who created / last saved it (old `tst_create` / `tst_change`); set by the app (see [History](18-history.md)) |
| `handbooks` | Association | All handbooks of this program, one per term |
| `active?` | Method | `expires_on` nil or in the future |

### Behavior Highlights

- `short_name` is unique.
- Cannot be destroyed while a `Handbook` references it (`dependent: :restrict_with_error`).
- Expired programs are hidden in "Prepare a term" and in the new‑handbook form. Their handbooks stay readable.
- One name only: English programs (DaCS, MLDS) already have English names. The handbook language comes from `default_language`, not from the name.

---

## Handbook::CurriculumModule (ActiveRecord Model)

```admonish info "What it represents"
A verified module code, independent of any term.
```

```admonish tip "Think of it as"
- "IAD" as an entry in the examination regulations, not the lecture that Prof. X gives in WS 2026/27.
- A verified version of `Lecture` in MaMpf
```

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `code` | DB column | Unique module code, printed and used in URLs (old Code `Name`, e.g. "IAD", "MB1") |
| `sort_key` | DB column | List order (old Code `Kurz`, e.g. "MB01"); defaults to `code` for new modules |
| `subject_area` | DB column (Enum), nullable | `math`, `cs`, `general` (old Fachgebiet: Mathematik, Informatik, Allgemeine Module). Optional, as in the old Code form |
| `info` | DB column | Free text, old `Info` as is ("ab WS 2020/21 im MHB", "Umbenennung von …") |
| `active` | DB column (Boolean) | `false` = no longer offered; hidden in "Add module" |
| `created_by_id`, `updated_by_id` | DB column, nullable | MaMpf `User` who created / last saved it (old `tst_create` / `tst_change`); set by the app (see [History](18-history.md)) |
| `module_editions` | Association | All `ModuleEdition`s of this module, one per term |
| `latest_name` | Method | `name` of the newest `ModuleEdition`, `nil` if none. Shown next to the code in lists (as in the old lists); not stored: the old Code has no name field, only `Info` (→ `info`) |
| `edition_for(term)` | Method | The `ModuleEdition` in a given term, or `nil` |

```admonish note "Printed name on `ModuleEdition`"
The printed name (`name`) lives on `ModuleEdition`, in its language, and is copied to the next term on clone. Renaming only changes that term and later clones; published handbooks of earlier terms keep their name. This matches the old system: Code has no name, Modulbezeichnung is per semester.
```

### Behavior Highlights

- `code` is required and unique. Old codes differ only by case in some places (`IIug_alt` / `IIuG_alt`, `IBa_100_neu` / `IBA_100_neu`), contain spaces (`MA6 IPR`) or umlauts (`ISWÖk`): uniqueness is case‑sensitive, and URLs must escape the code.
- Cannot be destroyed while a `ModuleEdition` exists. Use `active: false` instead.
- Creating a `CurriculumModule` does **not** create a `ModuleEdition`.
- A real rename in the old system usually got a **new code** (IOPWR → IOPSC, ISWÖk → ISWEco) with a note in both. Keep that practice; optional later: `replaced_by_id`.
- Program variants of one module are **separate codes** (IBa_100 / IBa_50, IPK_alt / IPK_neu).

### Usage Scenarios

- `CurriculumModule` `IAD` is created once.
- When the `Handbook` *Informatik BSc 100%, WS 2027/28* adds `IAD`, the `ModuleEdition` (IAD, WS 2027/28) is found or created.
- `MA4` is taught in English from WS 2027/28: its WS 2027/28 `ModuleEdition` gets `language: en` and name "Linear Algebra I" there. The WS 2026/27 `ModuleEdition` keeps "Lineare Algebra I".

---

## Term (MaMpf, reused)

```admonish info "What it represents"
A semester, e.g., "WS 2026/27". Existing MaMpf model, no changes.
```

| Used by | Via |
|---------|-----|
| `Handbook::Handbook` | `belongs_to :term` |
| `Handbook::ModuleEdition` | `belongs_to :term` |

### Behavior Highlights

- The old system's `Start` / `Ende` dates are not needed for handbooks.
- Terms are created by MaMpf admins (`/terms`); the Dean of Studies is one. The target `Term` must exist before "Prepare a term".
- Old "copy to next Semester" is replaced by "Prepare a term" (see [Cloning](16-cloning.md)).

---

## Migration from the Old System

- `code` = Name (printed form, e.g. `MB1`); `sort_key` = Kurz (`MB01`), as is. In the old framework `Kurz` is the short label that also sets the list order (Abfragen → Info: "Dies Feld bestimmt gleichzeitig die Sortierung").
- `subject_area` from Fachgebiet, as is; empty (`select ...`: ITA, SCAP, SCASP, SCMa, SCS, TEST) stays empty.
- `info` = Info as is.
- **Every Code is imported**, including the ~70 empty placeholders (MG*, MH*, …) and `TEST` ("bitte nicht löschen"). They have no description in the newest term, so they come in inactive and are hidden by the "Active only" filter.
- `active` = has a Modul in the newest semester with modules; flagged when Info says otherwise ("nicht mehr im MHB").
- `StudyProgram.expires_on`: `2099-01-01` → empty.
- `Term`: matched by season + year (old `2026/27 WiSe` → `WS 2026`); Start / Ende dropped.

## Not Migrated

| Old | Why |
|-----|-----|
| Fachgebiet table | Enum `subject_area` on `CurriculumModule` |
| Course Cycle table | Old values: other, SS, WS, WS/SS. Not referenced by the Modul edit form (Turnus is free text there), so dropped. `cycle` on `ModuleEdition` comes from Turnus |
| Course Source table | Old values: 01 Admin, 02 Semester‑Copy, 03/04 Dozent, 05 Test. Not in the Modul edit form → the old system set it itself. Derived: Semester‑Copy = `cloned_from` set and not edited since; Admin / Dozent = `updated_by_id` (see [History](18-history.md)); Test = migrated like any other description, listed in the import report ("old source 05 Test") |
| Fachgebiet on the per‑semester Modul | Belongs to `CurriculumModule`, not to the term |

```admonish note "Decided: lookup values move from the UI into code"
In the old system, staff could add or change lookup values in the UI (Fachgebiet, Course Cycle, Course Source tables). In the new system:

- `subject_area` is an **enum** (3 values, with `position`, DE / EN labels from the old Fachgebiet table) → a new value needs a developer.
- `cycle` is free text → nothing to maintain.
- Source is derived → nothing to maintain.

**To do: tell the staff** that a new Fachgebiet now goes through a developer (not a question; the enum stays).
```

---

## Database Tables

- `handbook_study_programs` - `StudyProgram`
- `handbook_curriculum_modules` - `CurriculumModule`
# Base Data: Handbook Series, Curriculum Modules, Terms

```admonish question "What is 'Base data'?"
The verified, term‑independent master data (Stammdaten) of the handbook: records that **are the same in every term**.

* `HandbookSeries`: "Informatik BSc 100%", "Informatik BSc 100% alt"
* `CurriculumModule`: "IAD", "MA4"
* `Term` (from MaMpf): "WS 2026/27"
* Everything that can differ per term: [`ModuleEdition`](03-module-editions.md)
```

| Model | New? | Old system |
|-------|------|------------|
| `Handbook::HandbookSeries` | new | Modulhandbuch (Liste / Edit) |
| `Handbook::CurriculumModule` | new | Code (Course → Code, StudDekanin → CodeList) |
| `Term` | **reused from MaMpf** | Semester |

## Problem

* MaMpf `Course` / `Lecture`: created by teachers, not verified → cannot be the source of an official document
* A study program exists in variants: degree, share **and PO version**
   * e.g. "Informatik BSc 100%" vs. "… alt", "Informatik Lehramt", "MSc DaCS"
   * each variant has its own handbook
* A module's printed name changes over time; changing it must not rewrite earlier terms

## Solution

* **Stable parent + per‑term child**, as in the old system
   * `HandbookSeries` (old Modulhandbuch) → `Handbook` per term
   * `CurriculumModule` (old Code) → `ModuleEdition` per term
* **`HandbookSeries`**: plain records (name, short name, default language, expire date)
   * no degree / share enums: the old data (Lehramt, alt PO, DaCS, MLDS) does not fit them, nothing uses them
   * Name: *series*, not *program*: one program + PO version = the line of handbooks over the terms
   * UI: still says "Study programs", as staff do
* **`CurriculumModule`**: one per module code
   * holds the identity (code, subject area, info), not the printed name
   * printed name: on `ModuleEdition`, in its language
* **`Term`**: reused from MaMpf, no new table

## Handbook::HandbookSeries (ActiveRecord Model)

```admonish info "What it represents"
The stable parent of one program's handbooks: a study program variant (program + PO version). One `Handbook` per term hangs below it.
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
| `created_by_id`, `updated_by_id` | DB column, nullable | MaMpf `User` who created / last saved it; see [History](18-history.md) |
| `handbooks` | Association | All handbooks of this program, one per term |
| `active?` | Method | `expires_on` nil or in the future |

### Used for

* Holds what is the same in every term: name, `short_name`, language, expiry; set once, not per handbook
* Links one program's handbooks over the terms: "Prepare a term" copies the newest one ([Cloning](16-cloning.md))
* One handbook per program and term: unique (`handbook_series_id`, `term_id`) ([Handbooks](04-handbooks.md))
* Stable public URL: `/modulhandbuch/<short_name>` = newest published term; the institute website links it once ([Public Pages](19-public-pages.md))
* Retires an old PO: `expires_on` hides it in "Prepare a term"; its handbooks stay readable
* Program page: all its handbooks, one per term ([Base Data flows](11-base-data.md) S4)

### Behavior

* `short_name`: unique
* Destroy: blocked while a `Handbook` references it (`dependent: :restrict_with_error`)
* Expired:
   * hidden in "Prepare a term" and the new‑handbook form
   * its handbooks stay readable
* Name: one only; English programs (DaCS, MLDS) already have English names
   * handbook language comes from `default_language`, not from the name

## Handbook::CurriculumModule (ActiveRecord Model)

```admonish info "What it represents"
A verified module code, independent of any term.
```

```admonish tip "Think of it as"
* "IAD" as an entry in the examination regulations, not the lecture that Prof. X gives in WS 2026/27
* a verified version of `Lecture` in MaMpf
```

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `code` | DB column | Unique module code, printed and used in URLs (old Code `Name`, e.g. "IAD", "MB1") |
| `sort_key` | DB column | List order (old Code `Kurz`, e.g. "MB01"); defaults to `code` for new modules |
| `subject_area` | DB column (Enum), nullable | `math`, `cs`, `general` (old Fachgebiet: Mathematik, Informatik, Allgemeine Module). Optional, as in the old Code form |
| `info` | DB column | Free text, old `Info` as is ("ab WS 2020/21 im MHB", "Umbenennung von …") |
| `active` | DB column (Boolean) | `false` = no longer offered; hidden in "Add module" |
| `created_by_id`, `updated_by_id` | DB column, nullable | MaMpf `User` who created / last saved it; see [History](18-history.md) |
| `module_editions` | Association | All `ModuleEdition`s of this module, one per term |
| `latest_name` | Method | `name` of the newest `ModuleEdition`, `nil` if none. Shown next to the code in lists; not stored (the old Code has no name field either) |
| `edition_for(term)` | Method | The `ModuleEdition` in a given term, or `nil` |

```admonish note "Printed name on `ModuleEdition`"
* `name` lives on `ModuleEdition`, in its language; copied to the next term on clone
* Renaming changes that term and later clones only; earlier published handbooks keep their name
* Same as the old system: Code has no name, Modulbezeichnung is per semester
```

### Used for

* One description per module and term: unique (`curriculum_module_id`, `term_id`)
   * IAD in BSc 100% and BSc 50% of WS 2026/27 = the same `ModuleEdition`; edit once, both change ([Module Editions](03-module-editions.md))
* Finds last term's text: the copy for IAD WS 2027/28 comes from IAD SoSe 2027 ([Cloning](16-cloning.md))
* Holds what is the same in every term: code, sort key, subject area, info
* "Add module" picks a code from a list: no typo modules (`IIug_alt` / `IIuG_alt`); inactive ones hidden ([Handbook Building](12-handbook-building.md))
* Module history: its description in every term, e.g. MA4 German → English in WS 2026/27 (mockup default; [Base Data flows](11-base-data.md) S2)
* Stable public URL: `/modulhandbuch/module/<code>` = newest published description ([Public Pages](19-public-pages.md))
* Safe rename of the printed name: per term on `ModuleEdition`, published terms keep theirs

### Behavior

* `code`: required, unique, case‑sensitive
   * old codes differ only by case (`IIug_alt` / `IIuG_alt`, `IBa_100_neu` / `IBA_100_neu`), contain spaces (`MA6 IPR`) or umlauts (`ISWÖk`)
   * URLs must escape the code
* Destroy: blocked while a `ModuleEdition` exists → use `active: false`
* Create: does **not** create a `ModuleEdition`
* Rename: a **new code** (old practice: IOPWR → IOPSC, ISWÖk → ISWEco, with a note in both)
   * optional later: `replaced_by_id`
* Program variants of one module: **separate codes** (IBa_100 / IBa_50, IPK_alt / IPK_neu)

### Usage

* `IAD`: created once
* Handbook *Informatik BSc 100%, WS 2027/28* adds `IAD` → `ModuleEdition` (IAD, WS 2027/28) found or created
* `MA4` taught in English from WS 2026/27
   * WS 2026/27 edition: `language: en`, name "Linear Algebra I"
   * SoSe 2026 edition: keeps "Lineare Algebra I"

## Term (MaMpf, reused)

```admonish info "What it represents"
A semester, e.g., "WS 2026/27". Existing MaMpf model, no changes.
```

| Used by | Via |
|---------|-----|
| `Handbook::Handbook` | `belongs_to :term` |
| `Handbook::ModuleEdition` | `belongs_to :term` |

* Old `Start` / `Ende`: not needed
* Created by: MaMpf admins (`/terms`); the Dean of Studies is one
   * the target `Term` must exist before "Prepare a term"
* Old "copy to next Semester" → "Prepare a term" ([Cloning](16-cloning.md))

## Not reused from MaMpf

* MaMpf has `Subject` (e.g. `math`) → `Program` (degree enum `bsc100`, `bsc50`, `msc`, `med`, …) → `Division` ↔ `Course`
   * looks like `HandbookSeries` → `Section` → `SectionEntry` ↔ module
* Not reused, because:
   * not verified: it classifies courses, students pick their program
   * no PO versions ("Informatik BSc 100%" vs. "… alt"), no terms
   * the old handbook data (Lehramt, alt PO, DaCS, MLDS) does not map 1:1
* `subject_area`: own enum for the same reason, not a link to `Subject`
* Later, if both sides need it: link `HandbookSeries` → `Program`

## Considered and Rejected

| Alternative | Why not |
|---|---|
| No `CurriculumModule`, only a `code` column on `ModuleEdition` | `subject_area`, `sort_key`, `info` repeated per term and can drift; no place for `active` or a locked code; a typo in a code (`IIug_alt` / `IIuG_alt` exist already) silently makes a "new module"; the old Code screen has no counterpart. A foreign key is safer than a string |
| No `ModuleEdition`, one description per module overwritten each term | Editing for the next term would change published handbooks of the current one; no per‑term status while two terms are live |
| No `HandbookSeries`, only `Handbook` with a program name | Name, short name (URLs), language, expiry repeated per term; no stable public URL for "newest handbook of this program" |
| Reuse MaMpf `Program` instead of `HandbookSeries` | See [Not reused from MaMpf](#not-reused-from-mampf) |

* Import rules and what is not migrated: [Migration](23-migration.md#base-data)

## Database Tables

* `handbook_series` - `HandbookSeries`
* `handbook_curriculum_modules` - `CurriculumModule`

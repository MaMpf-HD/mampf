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
| `ModuleHandbook::HandbookSeries` | new | Modulhandbuch (Liste / Edit) |
| `ModuleHandbook::CurriculumModule` | new | Code (Course → Code, StudDekanin → CodeList) |
| `Term` | **reused from MaMpf** | Semester |

## Problem

* MaMpf `Course` / `Lecture`: created by teachers, not verified → cannot be the source of an official document
* A study program exists in variants: degree, share **and PO** (Prüfungsordnung, examination regulations)
   * e.g. "Informatik BSc 100%" vs. "… alt", "Informatik Lehramt", "MSc DaCS"
   * each variant has its own handbook
* A module's printed name changes over time; changing it must not rewrite earlier terms

## Solution

* **Stable parent + per‑term child**, as in the old system
   * `HandbookSeries` (old Modulhandbuch) → `Handbook` per term
   * `CurriculumModule` (old Code) → `ModuleEdition` per term
* **`HandbookSeries`**: plain records (name, short name, default language, expire date)
   * no degree / share enums: the old data (Lehramt, alt PO, DaCS, MLDS) does not fit them, nothing uses them
   * Name: *series*, not *program*: one program + PO = the line of handbooks over the terms
   * UI: still says "Study programs", as staff do
* **`CurriculumModule`**: one per module code
   * holds the identity (code, subject area, info) and an internal working title, not the printed name
   * printed name: on `ModuleEdition`, as typed
* **`Term`**: reused from MaMpf, no new table

## ModuleHandbook::HandbookSeries (ActiveRecord Model)

```admonish info "What it represents"
One study program under one PO (Prüfungsordnung), **over all terms**. Not per term: the per‑term record is `Handbook`, one per term below the series.
```

```admonish tip "Think of it as"
The cover page of a handbook: "Modulhandbuch Informatik BSc 100%".
```

* **A new PO → a new series**; the old series runs on until its PO ends (`expires_on`)
* Old and new PO can run in the same term: two handbooks for one program (SoSe 2022: `MHB_Informatik_BSc_100_SS2022.pdf` + `…_SS2022_neuePO.pdf`)
* Example: the Informatik BSc series in the old system (old Modulhandbuch `Name`, PO from `Info`, `Expire Date`)

```
Informatik BSc
├── "Informatik BSc (alt PO 3.7.2012)"   PO 3.7.2012                                  expired 2024‑01‑01
├── "Informatik BSc 100% alt"            PO 26.03.2015, as passed                     expires 2026‑01‑01
│      └── one Handbook per term, … SoSe 2022, …
└── "Informatik BSc 100%"                PO 26.03.2015 + amendments 2021 / 2022 ("new PO",
                                           last 05.10.2022), from WiSe 2021/22          no expiry
       └── one Handbook per term, … SoSe 2022, …, WS 2026/27
```

* **Where the PO lives**: not a column; it is the reason a separate series exists
   * its date: in `name` ("alt") and `info`
   * per term: the title page in `Handbook#intro` ("Fassung vom … zur Prüfungsordnung vom …")
* **New PO or amendment?** Staff decide, not the date
   * Informatik BSc 100%: the "new PO" is formally the PO of 26.03.2015 with big amendments (2021 / 2022, incl. the rename from Angewandte Informatik to Informatik), run as its own series → its title page still says "Prüfungsordnung vom 26.03.2015"
   * small amendments ("letzte Änderung vom …"): no new series; staff update `info`
   * 05.10.2022 is a faculty‑wide amendment date (also Mathematik, DaCS, SciComp), not specific to one program

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `name` | DB column | Full name (e.g., "Informatik BSc 100%") |
| `short_name` | DB column | Short name, unique (e.g., "Informatik BSc 100"); used in URLs |
| `default_language` | DB column (Enum) | `de`, `en`; default language of its handbooks |
| `expires_on` | DB column, nullable | End of its PO; after this date the series is not offered for new terms |
| `info` | DB column | Free text (PO date, notes) |
| `created_by_id`, `updated_by_id` | DB column, nullable | MaMpf `User` who created / last saved it; see [History](18-history.md) |
| `handbooks` | Association | All handbooks of this series, one per term |
| `active?` | Method | `expires_on` nil or in the future |

### Used for

* Holds what is the same in every term: name, `short_name`, language, expiry; set once, not per handbook
* Links one series' handbooks over the terms: "Prepare a term" copies the newest one ([Cloning](16-cloning.md))
* One handbook per series and term: unique (`handbook_series_id`, `term_id`) ([Handbooks](04-handbooks.md))
* ⚑ If public pages are built: stable public URL `/modulhandbuch/<short_name>`; the institute website links it once ([Public Pages](19-public-pages.md))
* Program page: all its handbooks, one per term ([Base Data flows](11-base-data.md) S4)

### Behavior

* `short_name`: unique
* Destroy: blocked while a `Handbook` references it (`dependent: :restrict_with_error`)
* Expired (old PO ended):
   * hidden in "Prepare a term" and the new‑handbook form
   * its handbooks stay readable
* Name: one only; English programs (DaCS, MLDS) already have English names
   * handbook language comes from `default_language`, not from the name

## ModuleHandbook::CurriculumModule (ActiveRecord Model)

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
| `title` | DB column, nullable | Internal working title, any language; **never printed**. Shown next to `code` in lists, search and "Add module" |
| `subject_area` | DB column (Enum), nullable | `math`, `cs`, `general` (old Fachgebiet: Mathematik, Informatik, Allgemeine Module). Optional, as in the old Code form |
| `info` | DB column | Free text, old `Info` as is ("ab WS 2020/21 im MHB", "Umbenennung von …") |
| `active` | DB column (Boolean) | `false` = no longer offered; hidden in "Add module" |
| `created_by_id`, `updated_by_id` | DB column, nullable | MaMpf `User` who created / last saved it; see [History](18-history.md) |
| `module_editions` | Association | All `ModuleEdition`s of this module, one per term |
| `latest_name` | Method | `name` of the newest `ModuleEdition`, `nil` if none; not stored. Shown when `title` is empty |
| `edition_for(term)` | Method | The `ModuleEdition` in a given term, or `nil` |

```admonish decision "Printed name on ModuleEdition, working title here"
* `name` lives on `ModuleEdition`, as typed; copied to the next term on clone
* Renaming changes that term and later clones only; earlier terms keep their name
* Same as the old system: Code has no name, Modulbezeichnung is per semester
* `title`: one fixed name to recognise a module, because `latest_name`
   * is empty for modules without editions (~70 placeholders, new modules)
   * jumps when the newest term renames it or switches language (MA4 "Lineare Algebra I" → "Linear Algebra I")
   * old practice: the title was typed into `Info`, mixed with other notes
* `title` can go stale; it is never printed, so a stale title cannot reach a PDF
```

### Used for

* One description per module and term: unique (`curriculum_module_id`, `term_id`)
   * IAD in BSc 100% and BSc 50% of WS 2026/27 = the same `ModuleEdition`; edit once, both change ([Module Editions](03-module-editions.md))
   * handbook *Informatik BSc 100%, WS 2027/28* adds `IAD` → `ModuleEdition` (IAD, WS 2027/28) found or created
* Finds last term's text: the copy for IAD WS 2027/28 comes from IAD SoSe 2027 ([Cloning](16-cloning.md))
* Holds what is the same in every term: code, sort key, title, subject area, info
* "Add module" picks a code from a list: no typo modules; inactive ones hidden ([Handbook Building](12-handbook-building.md))
* Module history: its description in every term ([Base Data flows](11-base-data.md) S2)
   * e.g. MA4 taught in English from WS 2026/27 (mockup default): WS 2026/27 edition `teaching_language: en`, name "Linear Algebra I"; SoSe 2026 edition keeps "Lineare Algebra I"
* ⚑ If public pages are built: stable public URL `/modulhandbuch/module/<code>` ([Public Pages](19-public-pages.md))

### Behavior

* `code`: required, unique, case‑sensitive, kept exactly as typed
   * editable also after descriptions exist; the form warns first ("Used in N terms; public links and old handbooks show the new code"), see [Base Data flows](11-base-data.md) F2
   * old codes mix capitals (code `IIuG_alt` has sort key `IIug_alt`; `IBa_100` / `IBa_100_alt` / `IBA_100_neu`), contain spaces (`MA6 IPR`) or umlauts (`ISWÖk`)
   * URLs must escape the code
* Destroy: blocked while a `ModuleEdition` exists → use `active: false`
* Create: does **not** create a `ModuleEdition`
* New version of a module (old practice: IOPWR → IOPSC, ISWÖk → ISWEco): a new code, the old one deactivated, a note in both `info`s ([Base Data flows](11-base-data.md))
* Program variants of one module: **separate codes** (IBa_100 / IBa_50, IPK_alt / IPK_neu)

## Term (MaMpf, reused)

```admonish info "What it represents"
A semester, e.g., "WS 2026/27". Existing MaMpf model, no changes.
```

* Old Semester values, which MaMpf's `Term` covers:
   * Kurz `2026/27 WiSe`, Name `Wintersemester 2026/27`, `Start` / `Ende`
   * 2013 SoSe … 2030 SoSe, created in advance

## Considered and Rejected

| Alternative | Why not |
|---|---|
| No `CurriculumModule`, only a `code` column on `ModuleEdition` | `subject_area`, `sort_key`, `info` repeated per term and can drift; no place for `active` or one place to change a code; a typo in a code silently makes a "new module"; the old Code screen has no counterpart. A foreign key is safer than a string |
| No `ModuleEdition`, one description per module overwritten each term | Editing for the next term would change published handbooks of the current one; no per‑term status while two terms are live |
| No `HandbookSeries`, only `Handbook` with a program name | Name, short name (URLs), language, expiry repeated per term; no stable public URL for "newest handbook of this program" |
| Reuse MaMpf `Program` instead of `HandbookSeries` | Not verified (it classifies courses), no PO versions, no terms |

* Import rules and what is not migrated: [Migration](23-migration.md#base-data)

## Database Tables

* `module_handbook_series` - `HandbookSeries`
* `module_handbook_curriculum_modules` - `CurriculumModule`

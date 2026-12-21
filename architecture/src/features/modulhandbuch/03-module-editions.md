# Module Editions (Model) + Edition Copier (Service)

````admonish question "What is a 'Module Edition'?"
A `ModuleEdition` is the **description** of one `CurriculumModule` in one `Term`.

* Examples: "MA4 Lineare Algebra I, SoSe 2026, German, 8 LP", "MA4 Linear Algebra I, WS 2026/27, English, 8 LP"
* Old system: Modul (StudDekanin → ModulListe / Modul Edit, Course → Course Liste, Dozent → Course-Liste)
````

## Problem

* Name, content, teaching language, lecturer, ECTS change between terms → a description must be per term
* The same description appears in several `Handbook`s of one term (BSc 100% and BSc 50% both list IAD) → write it once, not per handbook
* Only released descriptions go into the official handbook; drafts must still be previewable

## Solution

* **One `ModuleEdition` per (`CurriculumModule`, `Term`)**, regardless of program
   * programs that need different texts use **separate codes** (IBa_100 / IBa_50, IPK_alt / IPK_neu), as in the old system
   * no per‑program `ModuleEdition`s
* Handbooks link editions through `SectionEntry`
* **One text per field**, printed as typed in every handbook: no DE + EN pairs, no translation
* **Teaching language** (`teaching_language`): a separate value, printed as the "Language" row
* **Printed name** (`name`) lives here, not on `CurriculumModule` ([Base Data](02-base-data.md))
* **Status** on the edition, shared by every handbook that lists it
* **`cloned_from_id`**: previous term's edition (shown as "Copied from")
* **`source`** (old Quelle): where the description came from; set once by the system, never typed ([Descriptions List](15-descriptions-list.md) L3)

````admonish decision "Why a hidden source column"
* Old system: each Modul had a **Quelle** (Course Source) that nobody typed; the system set it (e.g. "copy to next Semester" → `02 Semester-Copy`), staff only filtered by it (StudDekanin → ModulListe, [Old System](20-old-handbook-system-all-screens.md))
* Hidden: not on the edit form; shown read‑only (Details) and as filter / column on the descriptions list
* Stored, not worked out from `cloned_from_id`:
   * the old values must survive the import exactly ([R-MI-7](00a-requirements.md)); they cannot be calculated again (e.g. `04 geändert durch Dozent` says it was changed, not where it came from; `05 Test` has no rule at all)
   * new descriptions write `new` / `copied` into the same column → one Source filter for old and new terms
* Difference to the old Quelle: set once at creation, **never overwritten** on edit; "changed since creation" is its own filter from the timestamps (the old `04` mixed both questions)
````

````admonish decision "Why one text per field"
* Old system: a DE and an EN box for every field, but almost always only one is filled (e.g., IMS: EN only)
* Real handbooks have one language each
* DaCS (an English program): its handbook still lists German modules with German text (IT‑Sicherheit 2 / 3: "Language: Deutsch" under English labels)
* The printed language is not always one language: IMS is taught "German or English" → `teaching_language` has three values
````

## ModuleHandbook::ModuleEdition (ActiveRecord Model)

````admonish info "What it represents"
The description of one `CurriculumModule` in one `Term`, as it appears in every `Handbook` of that term that lists it.
````

````admonish tip "Think of it as"
The page "IAD Algorithmen und Datenstrukturen" in the WS 2026/27 handbooks, shared by every study program that offers it that term.
````

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `curriculum_module_id` | DB column | Foreign key to `ModuleHandbook::CurriculumModule` |
| `term_id` | DB column | Foreign key to MaMpf `Term` |
| `teaching_language` | DB column (Enum) | `de`, `en`, `de_or_en`; printed as "Language" in the handbook's language ("Deutsch / German", "Englisch / English", "Deutsch oder Englisch / German or English"); a new value = a code change |
| `name` | DB column | Printed name (old Modulbezeichnung) |
| `abbreviation` | DB column, nullable | Old `Kürzel` (free text); usually the code (`IMS`), sometimes more (`IITS2, ITSec2`) |
| `lv_number` | DB column (text), nullable | LV-Nr., free text, one number per line (`L 1100222032` / `E 1100222033`, `V …` / `Ü …`); placeholders like `110024XXXX` allowed |
| `ects` | DB column (string), nullable | Old `Leistungspunkte`, free text as typed: `4`, `3 ÜK`, `1 ÜK pro 30 h`, empty |
| text fields | DB columns (LaTeX) | See below |
| `responsible_user_id` | DB column, nullable | MaMpf `User`; owner of the description ([Roles & Permissions](00c-roles-and-permissions.md)). **Exactly one** (or none), as the old `Dozent (intern)`. The printed lecturers (`lecturers`) are free text and may name several |
| `internal_remarks` | DB column | Internal notes; never exported. Edited by the Dean only |
| `status` | DB column (Enum) | `created`, `checked`, `published` |
| `cloned_from_id` | DB column, nullable | Previous term's `ModuleEdition` this was copied from |
| `source` | DB column (string) | Old Quelle. Set once at creation, never changed, never typed: `new`, `copied`; imported: the old value as it was (`01 Admin`, `02 Semester-Copy`, `03 erstellt durch Dozent`, `04 geändert durch Dozent`, `05 Test`). Values fixed in code (`edition_source`). Shown read‑only; filter / column on the descriptions list |
| `created_by_id` | DB column, nullable | MaMpf `User` who created it (also by cloning); old `Erstellt` |
| `updated_by_id` | DB column, nullable | MaMpf `User` who saved last; not set by cloning ([History](18-history.md)) |
| `section_entries` | Association | Where this `ModuleEdition` is listed |
| `handbooks` | Association | `Handbook`s listing it (through `section_entries`) |
| `ects_value` | Method | Leading number of `ects` (`"3 ÜK"` → 3), `nil` if none; for sorting and filtering, never stored |
| `printed_abbreviation` | Method | `abbreviation` if present, else `curriculum_module.code`; what the export prints as Kürzel |
| `status=` | Enum setter | Set by hand; `published` needs the release right ([Roles & Permissions](00c-roles-and-permissions.md)) |

**Text fields**: one column each, LaTeX fragments as in the old form (mostly plain text with line breaks, a little math)

| Column | Old field |
|--------|-----------|
| `lecturers` | Lehrende |
| `workload` | Arbeitsaufwand |
| `duration` | Dauer |
| `cycle` | Turnus (replaces Course Cycle) |
| `format` | Lehrform / SWS |
| `learning_goals` | Lernziele |
| `topics` | Inhalt |
| `prerequisites` | Voraussetzungen |
| `usability` | Verwendbarkeit |
| `exam_scheme` | Prüfungsschema |
| `exam_modalities` | Prüfungsmodalitäten ⚑ stored, not printed (see below) |
| `credit_award` | Vergabe der LP |
| `literature` | Literatur |

* Export order and labels: as the old single‑module PDF
   * LV‑Nr., Name, Kürzel (= `printed_abbreviation`), LP (= `ects` as typed), Dauer, Angebotsturnus, Format, Arbeitsaufwand, Verwendbarkeit, Sprache, Lehrende, Prüfungsschema, Lernziele, Lerninhalte, Teilnahmevoraussetzungen, Vergabe der LP und Modulendnote, Nützliche Literatur
* Labels: in the handbook's language; values: as typed
* ⚑ `exam_modalities`: in the old Modul form (filled e.g. for IMS), but **not printed** in the old single‑module PDF (IACO) nor the printed handbook
   * the exam form reaches the reader through `credit_award` ("a graded oral examination"); `exam_scheme` is only a count ("1+1")
   * decided for now: keep the field, migrate its data as it is; whether it is printed is not considered now

```admonish example "Seen in the real handbook *Informatik MSc DaCS, version 15.07.2026*"
* English handbook with German descriptions (IT-Sicherheit 2/3, Projektseminar): labels English, values German ("Language: Deutsch")
* CP: empty in ~15 modules, `3 ÜK` / `1 ÜK pro 30 h` / `4 ÜK für 3 Zeitmonate` in the ÜK modules → `ects` stays free text
* LV-Nr.: two lines (lecture / exercise), placeholders `110024XXXX`, often empty → `lv_number` is free text
* Printed abbreviation `IITS2, ITSec2` for module `IITS2` → old `Kürzel` = `abbreviation`
   * (`MLat` instead of `ILat` is a new code from WS 2026/27, not an abbreviation)
* Many fields empty (Duration, Offered, Examination scheme) → every text field is optional
```

### Status Lifecycle

* Any value can be set directly
* Start: new editions `created`; copies keep the source's status ([EditionCopier](#modulehandbookeditioncopier-service-object))
* Manual flag: nothing changes it automatically; saving keeps it
* Who: Dean of Studies only (all three values); the assigned lecturer only edits the text ([Roles & Permissions](00c-roles-and-permissions.md))
* Export: each status level is a filter: All, Checked (`checked` + `published`), Official (`published` only) ([What each status does](14-review-and-publish.md#what-each-status-does))

### Behavior

* Unique on (`curriculum_module_id`, `term_id`), DB unique index
* Term guard: only listed in handbooks of the same `Term` ([Handbooks](04-handbooks.md))
* Shared across handbooks of one term
   * edit page shows "Used in: …" → the editor sees the reach of a change
   * status too: published for BSc 100% = published for BSc 50%
* Destroy: blocked while any `SectionEntry` references it
   * in no handbook → "Not in any handbook" in the list, deletable there

## ModuleHandbook::EditionCopier (Service Object)

```admonish info "What it represents"
Finds or builds the `ModuleEdition` for a **target term** from a **source `ModuleEdition`**.
```

| Method | Purpose |
|--------|---------|
| `initialize(source, term:)` | Source `ModuleEdition` and target `Term` |
| `call` | Returns the target‑term `ModuleEdition` (existing one if present, otherwise a new copy) and whether it was created |

### Behavior

* Existing edition for (`CurriculumModule`, `Term`): returned untouched, whatever its status; never a second one
* New copy: everything as it is (incl. `status`); only these differ from the source:
   * `term`: the target term
   * `cloned_from`: the source
   * `created_by_id`: the user who ran it; `updated_by_id`: empty
   * timestamps: new
   * `source`: `copied`
* ⚠ Keep in mind: race condition on clone / find‑or‑create (unique index on (`curriculum_module_id`, `term_id`))

* Import rules and what is not migrated: [Migration](23-migration.md#module-descriptions)

## Database Tables

* `module_handbook_module_editions` - Per‑term module descriptions with status and lineage

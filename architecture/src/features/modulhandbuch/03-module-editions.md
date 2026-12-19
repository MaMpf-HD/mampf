# Module Editions (Model) + Edition Copier (Service)

````admonish question "What is a 'Module Edition'?"
A `ModuleEdition` is the **description** of one `CurriculumModule` in one `Term`.

* Examples: "MA4 Lineare Algebra I, WS 2026/27, German, 8 LP", "MA4 Linear Algebra I, WS 2027/28, English, 8 LP"
* Old system: Modul (StudDekanin → ModulListe / Modul Edit, Course → Course Liste, Dozent → Course-Liste)
````

## Problem

* Name, content, language, lecturer, ECTS change between terms → a description must be per term
* The same description appears in several `Handbook`s of one term (BSc 100% and BSc 50% both list IAD) → write it once, not per handbook
* Only released descriptions go into the official handbook; drafts must still be previewable

## Solution

* **One `ModuleEdition` per (`CurriculumModule`, `Term`)**, regardless of program
   * programs that need different texts use **separate codes** (IBa_100 / IBa_50, IPK_alt / IPK_neu), as in the old system
   * no per‑program `ModuleEdition`s
* Handbooks link editions through `SectionEntry`
* **One language per edition**: name and text fields in that language, printed as is in every handbook
* **Printed name** (`name`) lives here, not on `CurriculumModule` ([Base Data](02-base-data.md))
* **Status** on the edition, shared by every handbook that lists it
* **`cloned_from_id`**: previous term's edition → "Compare with previous term" (word diff)

````admonish note "Why one language"
* Old system: a DE and an EN box for every field, but almost always only one is filled (e.g., IMS: EN only)
* The printed DaCS handbook has German modules inside an English handbook
````

---

## Handbook::ModuleEdition (ActiveRecord Model)

````admonish info "What it represents"
The description of one `CurriculumModule` in one `Term`, as it appears in every `Handbook` of that term that lists it.
````

````admonish tip "Think of it as"
The page "IAD Algorithmen und Datenstrukturen" in the WS 2026/27 handbooks, shared by every study program that offers it that term.
````

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `curriculum_module_id` | DB column | Foreign key to `Handbook::CurriculumModule` |
| `term_id` | DB column | Foreign key to MaMpf `Term` |
| `language` | DB column (Enum) | `de`, `en`; language of teaching and of the text |
| `name` | DB column | Printed name (old Modulbezeichnung) |
| `abbreviation` | DB column, nullable | Old `Kürzel` (free text); usually the code (`IMS`), sometimes more (`IITS2, ITSec2`) |
| `lv_number` | DB column (text), nullable | LV-Nr., free text, one number per line (`L 1100222032` / `E 1100222033`, `V …` / `Ü …`); placeholders like `110024XXXX` allowed |
| `ects` | DB column (string), nullable | Old `Leistungspunkte`, free text as typed: `4`, `3 ÜK`, `1 ÜK pro 30 h`, empty |
| text fields | DB columns (LaTeX) | See below |
| `responsible_user_id` | DB column, nullable | MaMpf `User`; owner of the description ([Roles & Permissions](00c-roles-and-permissions.md)). **Exactly one** (or none), as the old `Dozent (intern)`. The printed lecturers (`lecturers`) are free text and may name several |
| `internal_remarks` | DB column | Old `Dozent (intern)` + `Bemerkungen`; never exported |
| `status` | DB column (Enum) | `created`, `checked`, `published` |
| `cloned_from_id` | DB column, nullable | Previous term's `ModuleEdition` this was copied from |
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
| `exam_modalities` | Prüfungsmodalitäten |
| `credit_award` | Vergabe der LP |
| `literature` | Literatur |

* Export order and labels: as the old single‑module PDF
   * LV‑Nr., Name, Kürzel (= `printed_abbreviation`), LP (= `ects` as typed), Dauer, Angebotsturnus, Format, Arbeitsaufwand, Verwendbarkeit, Sprache, Lehrende, Prüfungsschema, Lernziele, Lerninhalte, Teilnahmevoraussetzungen, Vergabe der LP und Modulendnote, Nützliche Literatur
* Labels: in the handbook's language; values: in the edition's language

```admonish example "Seen in the real handbook *Informatik MSc DaCS, version 15.07.2026*"
* English handbook with German descriptions (IT-Sicherheit 2/3, Projektseminar): labels English, values German ("Language: Deutsch")
* CP: empty in ~15 modules, `3 ÜK` / `1 ÜK pro 30 h` / `4 ÜK für 3 Zeitmonate` in the ÜK modules → `ects` stays free text
* LV-Nr.: two lines (lecture / exercise), placeholders `110024XXXX`, often empty → `lv_number` is free text
* Printed abbreviation `IITS2, ITSec2` for module `IITS2` → old `Kürzel` = `abbreviation`
   * (`MLat` instead of `ILat` is a new code from WS 2026/27, not an abbreviation)
* Many fields empty (Duration, Offered, Examination scheme) → every text field is optional
```

### Status Lifecycle

````mermaid
stateDiagram-v2
    [*] --> created: new
    created --> checked
    created --> published
    checked --> published
    checked --> created
    published --> checked
    published --> created
````

* Start: new editions `created`; copies keep the source's status ([EditionCopier](#handbookeditioncopier-service-object))
* Manual flag: nothing changes it automatically; saving keeps it
   * the save names every affected `Handbook`
* Who: Dean of Studies only (all three values); the assigned lecturer only edits the text ([Roles & Permissions](00c-roles-and-permissions.md))
* Export: official = `published` only; draft = all (old: PDF vs Draft PDF, `draft=1`)
* Open: what `checked` changes → [Review & Publish](14-review-and-publish.md)

### Behavior

* Unique on (`curriculum_module_id`, `term_id`), DB unique index
* Term guard: only listed in handbooks of the same `Term` ([Handbooks](04-handbooks.md))
* Shared across handbooks of one term
   * edit page shows "Used in: …" → the editor sees the reach of a change
   * status too: published for BSc 100% = published for BSc 50%
* Destroy: blocked while any `SectionEntry` references it
   * in no handbook → "Not in any handbook" in the list, deletable there

---

## Handbook::EditionCopier (Service Object)

```admonish info "What it represents"
Finds or builds the `ModuleEdition` for a **target term** from a **source `ModuleEdition`**.
```

| Method | Purpose |
|--------|---------|
| `initialize(source, term:)` | Source `ModuleEdition` and target `Term` |
| `call` | Returns the target‑term `ModuleEdition` (existing one if present, otherwise a new copy) and whether it was created |

### Behavior

* Existing edition for (`CurriculumModule`, `Term`): returned untouched, whatever its status; never a second one
* New copy: everything as it is, only the term changes
   * `language`, `name`, `abbreviation`, `lv_number`, `ects`, all text fields, `responsible_user_id`, `internal_remarks`, **`status`**
   * sets `cloned_from: source`
   * inactive curriculum modules are copied too ([Cloning](16-cloning.md))

```admonish warning "Race condition"
* Two admins clone into the same term at once → both see "missing", both insert
* The unique index rejects the second insert
* `EditionCopier` rescues `ActiveRecord::RecordNotUnique` and returns the existing edition as reused
```

---

* Import rules and what is not migrated: [Migration](23-migration.md#module-descriptions)

## Database Tables

* `handbook_module_editions` - Per‑term module descriptions with status and lineage

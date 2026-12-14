# Module Editions (Model) + Edition Copier (Service)

````admonish question "What is a 'Module Edition'?"
A `ModuleEdition` is the **description** of one `CurriculumModule` in one `Term`.

- **Common Examples:** "MA4 Lineare Algebra I, WS 2026/27, German, 8 LP", "MA4 Linear Algebra I, WS 2027/28, English, 8 LP"
- **Old system:** Modul (StudDekanin → ModulListe / Modul Edit, Course → Course Liste, Dozent → Course-Liste)
````

## Problem Overview

- Name, content, language, lecturer and ECTS can change between terms, so a description must be term‑specific.
- The same description appears in several `Handbook`s of the same term (e.g., Informatik BSc 100% and BSc 50% both list IAD). It must be written once, not per handbook.
- Only released descriptions may appear in the official handbook; drafts must still be previewable.

## Solution Architecture

- **One `ModuleEdition` per (`CurriculumModule`, `Term`)**, regardless of study program.
  * Where programs need different texts, the old system uses **separate `CurriculumModule` codes** (IBa_100 / IBa_50, IPK_alt / IPK_neu). Keep that; no per‑program `ModuleEdition`s.
- `Handbook`s link `ModuleEdition`s through `Handbook::SectionEntry`.
- **One language per `ModuleEdition`.** Name and all text fields are written in that language and printed as is in every `Handbook`, whatever the handbook's language.
- **Printed name lives here** (`name`), not on `CurriculumModule` (see [Base Data](02-base-data.md)).
- **Status** on the `ModuleEdition`, shared by every `Handbook` that lists it.
- **`cloned_from_id`** links to the previous term's `ModuleEdition`. Needed for "Compare with previous term" (word diff while reviewing).

````admonish note "Why one language"
The old system has a DE and an EN box for every field, but in the data almost always only one is filled (e.g., IMS: EN only). One language per `ModuleEdition` matches how it is actually used.

**TODO: confirm with the staff that one language is enough.**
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
| `responsible_user_id` | DB column, nullable | MaMpf `User`; owner of the description (see [Roles & Permissions](00c-roles-and-permissions.md)). **Exactly one** (or none): one responsible per description is enough, as the old `Dozent (intern)` field. The printed lecturers (`lecturers`, old `Lehrende`) are free text and may name several |
| `internal_remarks` | DB column | Old `Dozent (intern)` + `Bemerkungen`; never exported |
| `status` | DB column (Enum) | `created`, `checked`, `published` |
| `cloned_from_id` | DB column, nullable | Previous term's `ModuleEdition` this was copied from |
| `created_by_id` | DB column, nullable | MaMpf `User` who created it (also by cloning); old `Erstellt` |
| `updated_by_id` | DB column, nullable | MaMpf `User` who saved last; not set by cloning (see [History](18-history.md)) |
| `section_entries` | Association | Where this `ModuleEdition` is listed |
| `handbooks` | Association | `Handbook`s listing it (through `section_entries`) |
| `ects_value` | Method | Leading number of `ects` (`"3 ÜK"` → 3), `nil` if none; for sorting and filtering, never stored |
| `printed_abbreviation` | Method | `abbreviation` if present, else `curriculum_module.code`; what the export prints as Kürzel |
| `status=` | Enum setter | Set by hand; `published` needs the release right (see [Roles & Permissions](00c-roles-and-permissions.md)) |

**Text fields** (one column each, LaTeX fragments as in the old form: mostly plain text with line breaks, a little math):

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

The export order and labels follow the old single‑module PDF (LV‑Nr., Name, Kürzel (= `printed_abbreviation`), LP (= `ects` as typed), Dauer, Angebotsturnus, Format, Arbeitsaufwand, Verwendbarkeit, Sprache, Lehrende, Prüfungsschema, Lernziele, Lerninhalte, Teilnahmevoraussetzungen, Vergabe der LP und Modulendnote, Nützliche Literatur). Labels are printed in the `Handbook`'s language; the values in the `ModuleEdition`'s language.

```admonish example "Seen in the real handbook *Informatik MSc DaCS, version 15.07.2026*"
- An English handbook with German descriptions (IT-Sicherheit 2/3, Projektseminar): labels English, values German ("Language: Deutsch").
- CP empty in about 15 modules, `3 ÜK` / `1 ÜK pro 30 h` / `4 ÜK für 3 Zeitmonate` in the ÜK modules → `ects` stays free text, as in the old form.
- LV-Nr. on two lines (lecture / exercise), placeholders `110024XXXX`, often empty → `lv_number` is free text.
- Printed abbreviation `IITS2, ITSec2` for the module `IITS2` → old `Kürzel` = `abbreviation`. (`MLat` instead of `ILat` is a new code from WS 2026/27, not an abbreviation.)
- Many fields empty (Duration, Offered, Examination scheme): every text field is optional.
```

### Status Lifecycle

````mermaid
stateDiagram-v2
    [*] --> created: new or copied
    created --> checked
    created --> published
    checked --> published
    checked --> created
    published --> checked
    published --> created
````

- New and copied `ModuleEdition`s start as `created`.
- The status is a **manual flag**: nothing changes it automatically; saving keeps the status. The save names every affected `Handbook`.
- The status is set by the Dean of Studies only (all three values); the assigned lecturer only edits the text (see [Roles & Permissions](00c-roles-and-permissions.md)).
- Official export shows `published` only; draft export shows all (old: PDF vs Draft PDF, `draft=1`).

```admonish warning "⚑ Open: what does `checked` change?"
`checked` only affects export and views; how exactly is not yet clear (e.g., a "checked + published" draft export). **TODO: ask the staff.** See [Review & Publish](14-review-and-publish.md).
```

### Behavior Highlights

- Unique on (`curriculum_module_id`, `term_id`), with a DB unique index.
- Term guard: only listed in `Handbook`s of the same `Term` (see [Handbooks](04-handbooks.md)).
- Shared across `Handbook`s of the same term; the edit page shows "Used in: …" so the editor sees the reach of a change.
- Cannot be destroyed while any `SectionEntry` references it. Not in any `Handbook` → shown as "Not in any handbook" in the list, deletable there.
- Status is per `ModuleEdition` → published for BSc 100% means published for BSc 50% too.

### Migration from the Old System

- **One language per description** (decided, as the printed DaCS handbook: each module in one language, e.g. IT-Sicherheit 2 / 3 German inside the English handbook). Take the language whose fields are filled. If both are filled, take the one matching Lehrsprache and list the record in the import report.
- `name` from Modulbezeichnung in the chosen language.
- `ects` from Leistungspunkte, as typed. Values without a leading number are listed in the import report (no fix needed).
- `lv_number` from LV‑Nr. in the chosen language, as text, line breaks kept (DE and EN differ only by prefix, e.g. `V 110022xxx0` / `L 110022xxx0`).
- `abbreviation` from `Kürzel`, as typed (e.g. `IMS` in the IMS record of SoSe 2026). The placeholder "info-kürzel" becomes empty.
- `language` from the filled fields; Lehrsprache is free text ("English") and only used as a tie‑breaker.
- `responsible_user_id` is **new**: the old Modul form has no link to a user account. `Lehrende` (printed names) and `Dozent (intern)` are free text; `Erstellt` / `Geändert` name the author, not the lecturer. (How the old Dozent tab decided which rows a lecturer may edit is not visible.)
  New idea for the import: match the email in `Dozent (intern)` ("Dr. X (x@iwr.uni-heidelberg.de)") against MaMpf users; no match → empty, listed in the import report, and the Dean assigns it. The text itself goes to `internal_remarks`, unchanged.
- `created_at` / `updated_at` from Erstellt / Geändert; the user names there ("[Nachname, Vorname]") → `created_by_id` / `updated_by_id` if they can be matched, else empty. `[X]` (no user, e.g. after the semester copy) → empty. `2001-01-01 00:00:00` in `Geändert` is a placeholder for "never changed" → `updated_at = created_at`.

---

## Handbook::EditionCopier (Service Object)

```admonish info "What it represents"
Finds or builds the `ModuleEdition` for a **target term** from a **source `ModuleEdition`**.
```

| Method | Purpose |
|--------|---------|
| `initialize(source, term:)` | Source `ModuleEdition` and target `Term` |
| `call` | Returns the target‑term `ModuleEdition` (existing one if present, otherwise a new copy) and whether it was created |

### Behavior Highlights

- Never creates a second `ModuleEdition` for the same (`CurriculumModule`, `Term`); returns the existing one untouched, whatever its status.
- Copies everything as it is: `language`, `name`, `abbreviation`, `lv_number`, `ects`, all text fields, `responsible_user_id`, `internal_remarks`, **`status`**; only the term changes, and `cloned_from: source` is set. Inactive curriculum modules are copied too (see [Cloning](16-cloning.md)).

```admonish warning "Race condition"
Two admins cloning into the same term at once: both see "missing" and both insert. The unique index rejects the second insert; `EditionCopier` rescues `ActiveRecord::RecordNotUnique` and returns the existing `ModuleEdition` as reused.
```

---

## Not Migrated

| Old | Why |
|-----|-----|
| Fachgebiet, Kürzel / Code on Modul | Come from `CurriculumModule` |
| Second language of every field (DE/EN pairs) | One language per `ModuleEdition` |
| LV-Nr. (EN), Leistungspunkte (EN) | One value is enough |
| `prerequisites`, `sugknowledge`, `objective` (JSON) | Obsolete since WS 2015/16 |
| Course Source (Quelle) | Derived from `cloned_from`, `updated_by_id` and timestamps (see [History](18-history.md)) |
| `sws_vorlesung`, `sws_uebung`, `leistungspunkte_lsf`, `typ_veranstaltung_lsf`, `lsfsort`, LSF-Sortierung | **TODO: verify if still needed (LSF replaced by heiCO since SoSe 2024). Do not implement anything related to this.** |

---

## Database Tables

- `handbook_module_editions` - Per‑term module descriptions with status and lineage
````

**Follow-up in the Base Data file:** the ⚑ name box there still says `name_de`, `name_en` on `ModuleEdition`. It becomes:
- **B. On `ModuleEdition`** (`name`, in the `ModuleEdition`'s language, copied to the next term on clone).
- Usage scenario: "…its WS 2027/28 `ModuleEdition` gets `language: en` and name "Linear Algebra I" on the WS 2027/28 `ModuleEdition`…"

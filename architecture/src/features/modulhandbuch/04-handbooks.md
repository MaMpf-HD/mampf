# Handbooks

```admonish question "What is a 'Handbook'?"
A `Handbook` is the ordered list of modules a `HandbookSeries` offers in a `Term`.

* Example: "Modulhandbuch Informatik BSc 100%, WS 2026/27"
* Contains: ordered `Section`s with ordered references to `ModuleEdition`s, plus its own intro (title page, opening chapters)
* Never holds module content
```

| Model | Old system |
|-------|------------|
| `Handbook::Handbook` | (Modulhandbuch, Semester): implicit, plus Latex Elemente (Header / Intro / Footer) |
| `Handbook::Section` | Gruppierung (Modulhandbuch → GruppierungListe / Edit) |
| `Handbook::SectionEntry` | Zusammenstellung (Modulhandbuch → ZusammenstellungListe) |

## Problem

* Each program publishes its own handbook per term, grouped into sections ("Pflichtmodule Informatik", "Wahlmodule Informatik", "Anwendungsgebiet")
* The same `ModuleEdition` can sit in several handbooks of one term
* A module offered for program K in term X may be missing for K in term Y → must work without flags on the module
* Each handbook has its own intro (title page, Präambel, Studienverlaufspläne) and text around sections
   * old system: raw LaTeX per (Modulhandbuch, Semester)

## Solution

* **`Handbook` = (`HandbookSeries`, `Term`)**, unique
   * one series per handbook; the old system never combines programs (BSc 100% and BSc 50% are separate)
* **One language per handbook**, default from `HandbookSeries#default_language`
   * applies to: intro, section titles, field labels
   * edition text: printed in the edition's language
* **Intro**: LaTeX on `Handbook`, taken over as is (old Latex Element Intro)
   * LaTeX style: a reusable `LatexLayout`, picked per handbook
   * module page layout: template
   * `title` / `issue_date`: management fields, not printed
   * old → new: [LaTeX](22-latex.md)
* **`Section`s** belong to exactly one handbook; reuse across handbooks is not worth the coupling
* **Membership only through `SectionEntry`**: no direct `Handbook` ↔ `ModuleEdition` link → one source of truth
   * "in K for X but not for Y" = which entries exist
* **Order**: `position` on sections and entries (replaces the old `Kurz` prefix "01 …", "02 …")

```admonish tip "Glossary (Handbooks)"
* **Handbook:** program + term + intro + ordered sections
* **Section:** titled group inside a handbook, with optional intro / outro
* **Entry:** one `ModuleEdition` placed in a section at a position
```

---

## Handbook::Handbook (ActiveRecord Model)
**_The Document_**

```admonish info "What it represents"
The module handbook of one `HandbookSeries` for one `Term`.
```

```admonish tip "Think of it as"
The printed PDF without the module pages: cover, Präambel, table of contents, Studienverlaufspläne, section headings. Module pages (`ModuleEdition`s) are shared with other handbooks of the same term.
```

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `handbook_series_id` | DB column | Foreign key to `Handbook::HandbookSeries` |
| `term_id` | DB column | Foreign key to MaMpf `Term` |
| `language` | DB column (Enum) | `de`, `en`; default from the `HandbookSeries` |
| `title` | DB column | Management only, not printed: lists, editor, public page header (default "Modulhandbuch <program name>") |
| `issue_date` | DB column, nullable | Management only, not printed: "version as of"; set when publishing (default today) |
| `latex_layout_id` | DB column | Foreign key to `Handbook::LatexLayout`; default layout for new handbooks, copied by cloning |
| `intro` | DB column (LaTeX) | Everything before the first section, as typed: title page (with its own date), `\tableofcontents`, Präambel, Studienverlaufspläne, opening chapters (old Latex Element Intro) |
| `status` | DB column (Enum) | `draft`, `published` |
| `published_at` | DB column, nullable | Set on publish |
| `cloned_from_id` | DB column, nullable | Source `Handbook` |
| `created_by_id`, `updated_by_id` | DB column, nullable | MaMpf `User` who created / last saved it, incl. changes to its sections / entries ([History](18-history.md)) |
| `sections` | Association | Ordered `Section`s |
| `module_editions` | Association | All `ModuleEdition`s, through sections and entries |
| `status_counts` | Method | `{ created: n, checked: n, published: n }` over its `ModuleEdition`s |

### Behavior

* Unique on (`handbook_series_id`, `term_id`)
* Destroy:
   * destroys its sections and entries, **never** the editions
   * blocked while `published` → unpublish first
* Saving a section or entry touches the handbook (`updated_at`, `updated_by_id`); they have no `*_by` columns ([History](18-history.md))
* Status: independent of edition status
   * published handbook → visible on public pages
   * which editions are printed: the export filter ([Export](17-export.md))
* Cloning ([Cloning](16-cloning.md)):
   * copies `language`, `title`, `latex_layout_id`, `intro`, all sections and entries as they are (inactive modules included)
   * resets `issue_date`, `status: :draft`, `published_at`
   * sets `cloned_from`
* New empty handbook: default `intro` from the template (title page, `\tableofcontents`)
* Studienverlaufspläne: part of `intro` (text + `tabular`)
* `\label` / `\pageref`: work across `intro` and sections (one `.tex` file)

---

## Handbook::Section (ActiveRecord Model)
**_A Chapter of the Handbook_**

```admonish info "What it represents"
A titled, ordered group of `ModuleEdition`s inside one `Handbook`.
```

```admonish tip "Think of it as"
A heading in the PDF with its intro text: "Pflichtmodule Informatik", "Wahlmodule Informatik".
```

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `handbook_id` | DB column | Foreign key to the `Handbook` |
| `title` | DB column, nullable | Heading text, in the `Handbook`'s language; empty = no heading. Picked from a suggestion or typed ([LaTeX → Headings](22-latex.md#headings)) |
| `heading_level` | DB column (Enum) | `chapter`, `section` (old "Überschrift in Tex als") |
| `intro` | DB column (LaTeX), nullable | Text before the modules (old Latex Intro) |
| `outro` | DB column (LaTeX), nullable | Text after the modules (old Latex Extro), e.g. `\newpage` |
| `info` | DB column, nullable | Internal note, not printed (old Gruppierung Info) |
| `position` | DB column | Order within the `Handbook` |
| `cloned_from_id` | DB column, nullable | Same `Section` in the source `Handbook` (old Vorsemester Gruppierung) |
| `section_entries` | Association | Ordered `SectionEntry`s |

### Behavior

* `title`: one, not DE/EN (a section belongs to one handbook, which has one language)
* Levels: `heading_level` chapter / section, flat list (decided; confirmed by the DaCS handbook)
   * both can hold modules: "3 Compulsory modules" (chapter) or "4 Elective modules" → "4.2 Modules from computer science" (section)
   * third level ("4.3.1 Bachelor of Mathematics"): `\subsection{…}` inside `intro`, not a record
* Without entries: valid
   * text‑only sections ("4.1 Module assignment to subject areas" with a table, "4.4 Modules from MSc Physics")
   * chapter headings above sections
* Numbering: generated, never typed ([LaTeX → Numbering](22-latex.md#numbering-in-the-editor))
   * the editor counts the `\chapter{…}` lines in `Handbook#intro` and numbers on from there
   * DaCS: intro prints chapters 1 and 2 → first section is "3"
   * typed references go stale (DaCS says "Section 2.3" for today's 4.2)
* Old way, chapters inside LaTeX text (e.g. "Wahlbereich" in the Extro of section 2): taken over as is
   * headings inside an Extro are listed in the import report
   * the Dean can turn one into its own section (chapter, no entries)
* Delete with entries: asks first; removes the entries, never the editions (old system: blocked while non‑empty)

---

## Handbook::SectionEntry (ActiveRecord Model)
**_A Module's Place in a Section_**

```admonish info "What it represents"
The placement of one `ModuleEdition` at a position in one `Section`.
```

```admonish tip "Think of it as"
* Library analogy: a reading list entry pointing at a book; many reading lists can point at the same book
* Comparison: the role `Registration::Item` plays for registerables: a listing, not the thing itself
```

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `section_id` | DB column | Foreign key to the `Section` |
| `module_edition_id` | DB column | Foreign key to the `ModuleEdition` |
| `position` | DB column | Order within the `Section` |

### Behavior

* An edition appears at most once per **handbook** (not only per section)
* Term guard: the edition's term = the handbook's term
* Remove: never deletes the edition

### Usage

* **Add, edition exists**: *IAD* in *Informatik BSc 50%, WS 2026/27*
   * the WS 2026/27 edition exists (added by BSc 100%) → entry points at it
* **Add, no edition yet**: UI offers "empty" or "copy from previous term" ([EditionCopier](03-module-editions.md#handbookeditioncopier-service-object)), then creates the entry
* **Move**: entry changes `section_id` and `position`; the edition is untouched

---

## ERD

```mermaid
erDiagram
  "Handbook::HandbookSeries" ||--o{ "Handbook::Handbook" : "one per term"
  TERM ||--o{ "Handbook::Handbook" : scopes
  "Handbook::Handbook" ||--o{ "Handbook::Section" : contains
  "Handbook::Section" ||--o{ "Handbook::SectionEntry" : orders
  "Handbook::ModuleEdition" ||--o{ "Handbook::SectionEntry" : "listed via"
  "Handbook::Handbook" |o--o{ "Handbook::Handbook" : "cloned_from"
  "Handbook::Section" |o--o{ "Handbook::Section" : "cloned_from"
```

---

* Import rules and what is not migrated: [Migration](23-migration.md#handbooks-sections-entries)

## Database Tables

* `handbook_handbooks` - One per (`HandbookSeries`, `Term`), with intro
* `handbook_latex_layouts` - Reusable LaTeX styles, one is the default
* `handbook_sections` - Ordered sections of a `Handbook`
* `handbook_section_entries` - Ordered (`Section`, `ModuleEdition`) placements

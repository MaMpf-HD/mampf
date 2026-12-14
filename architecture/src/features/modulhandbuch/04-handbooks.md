# Handbooks

```admonish question "What is a 'Handbook'?"
A `Handbook` is the ordered list of modules a `StudyProgram` offers in a `Term`.

- **Common Examples:** "Modulhandbuch Informatik BSc 100%, WS 2026/27"
- **In this context:** A container of ordered `Section`s, each holding ordered references to `ModuleEdition`s, plus the handbook's own intro (title page, opening chapters). It never holds module content.
```

| Model | Old system |
|-------|------------|
| `Handbook::Handbook` | (Modulhandbuch, Semester): implicit, plus Latex Elemente (Header / Intro / Footer) |
| `Handbook::Section` | Gruppierung (Modulhandbuch → GruppierungListe / Edit) |
| `Handbook::SectionEntry` | Zusammenstellung (Modulhandbuch → ZusammenstellungListe) |

## Problem Overview

- Each `StudyProgram` publishes its own handbook per term, grouped into sections (e.g., "Pflichtmodule Informatik", "Wahlmodule Informatik", "Anwendungsgebiet").
- The same `ModuleEdition` can sit in several `Handbook`s of the same term.
- A module offered for program K in term X may be missing for K in term Y; this must be expressible without flags on the module.
- Each handbook has its own intro (title page, Präambel, Studienverlaufspläne) and text around sections (intro before the modules, closing text after). The old system stores these as raw LaTeX per (Modulhandbuch, Semester).

## Solution Architecture

- **`Handbook` = (`StudyProgram`, `Term`)**, unique. One `StudyProgram` per `Handbook`; the old system never combines programs (BSc 100% and BSc 50% are separate Modulhandbücher).
- **One language per `Handbook`**, default from `StudyProgram#default_language`. It applies to the handbook's own text (intro, section titles, field labels). `ModuleEdition` text is printed in the `ModuleEdition`'s language.
- **Intro as LaTeX on `Handbook`, taken over as is** (old Latex Element Intro: title page, TOC, opening chapters). LaTeX style in a reusable `LatexLayout` that each handbook picks; module page layout in the template. `title` / `issue_date` are management fields, not printed. Old → new: see [LaTeX](22-latex.md).
- **`Section`s belong to exactly one `Handbook`**; reuse across handbooks is not worth the coupling.
- **Membership only through `SectionEntry`**: no direct `Handbook` ↔ `ModuleEdition` link, so there is one source of truth. "Module belongs to K in X but not in Y" falls out of which entries exist.
- **Ordering via `position`** on `Section`s and `SectionEntry`s. Replaces the old sort by `Kurz` prefix ("01 …", "02 …").

```admonish tip "Glossary (Handbooks)"
- **Handbook:** program + term + intro + ordered sections.
- **Section:** titled group inside a handbook, with optional intro / outro.
- **Entry:** one `ModuleEdition` placed in a section at a position.
```

---

## Handbook::Handbook (ActiveRecord Model)
**_The Document_**

```admonish info "What it represents"
The module handbook of one `StudyProgram` for one `Term`.
```

```admonish tip "Think of it as"
The printed PDF without the module pages: cover, Präambel, table of contents, Studienverlaufspläne, section headings. Module pages (`ModuleEdition`s) are shared with other handbooks of the same term.
```

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `study_program_id` | DB column | Foreign key to `Handbook::StudyProgram` |
| `term_id` | DB column | Foreign key to MaMpf `Term` |
| `language` | DB column (Enum) | `de`, `en`; default from the `StudyProgram` |
| `title` | DB column | Management only, not printed: lists, editor, public page header (default "Modulhandbuch <program name>") |
| `issue_date` | DB column, nullable | Management only, not printed: "version as of"; set when publishing (default today) |
| `latex_layout_id` | DB column | Foreign key to `Handbook::LatexLayout`; default layout for new handbooks, copied by cloning |
| `intro` | DB column (LaTeX) | Everything before the first section, as typed: title page (with its own date), `\tableofcontents`, Präambel, Studienverlaufspläne, opening chapters (old Latex Element Intro) |
| `status` | DB column (Enum) | `draft`, `published` |
| `published_at` | DB column, nullable | Set on publish |
| `cloned_from_id` | DB column, nullable | Source `Handbook` |
| `created_by_id`, `updated_by_id` | DB column, nullable | MaMpf `User` who created / last saved it, incl. changes to its `Section`s / `SectionEntry`s; set by the app (see [History](18-history.md)) |
| `sections` | Association | Ordered `Section`s |
| `module_editions` | Association | All `ModuleEdition`s, through sections and entries |
| `status_counts` | Method | `{ created: n, checked: n, published: n }` over its `ModuleEdition`s |

### Behavior Highlights

- Unique on (`study_program_id`, `term_id`).
- Destroying a `Handbook` destroys its `Section`s and `SectionEntry`s, **never** the `ModuleEdition`s.
- Saving a `Section` or `SectionEntry` touches the `Handbook` (`updated_at`, `updated_by_id`); they have no `*_by` columns of their own (see [History](18-history.md)).
- A `published` `Handbook` cannot be destroyed; unpublish it first.
- `Handbook` status and `ModuleEdition` status are independent: publishing the `Handbook` makes it visible to read‑only users and the public; which `ModuleEdition`s are printed is decided by the export filter (see [Export](17-export.md)).
- Cloning copies `language`, `title`, `latex_layout_id`, `intro` and all sections and entries as they are (inactive modules included); resets `issue_date`, `status: :draft`, `published_at`; sets `cloned_from` (see [Cloning](16-cloning.md)).
- An empty new handbook gets a default `intro` from the template (title page, `\tableofcontents`).
- Studienverlaufspläne are part of `intro` (text + `tabular`). `\label` / `\pageref` work across `intro` and sections (one `.tex` file).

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
| `title` | DB column, nullable | Heading text, in the `Handbook`'s language; empty = no heading. Picked from a suggestion or typed (see [LaTeX → Headings](22-latex.md#headings)) |
| `heading_level` | DB column (Enum) | `chapter`, `section` (old "Überschrift in Tex als") |
| `intro` | DB column (LaTeX), nullable | Text before the modules (old Latex Intro) |
| `outro` | DB column (LaTeX), nullable | Text after the modules (old Latex Extro), e.g. `\newpage` |
| `info` | DB column, nullable | Internal note, not printed (old Gruppierung Info) |
| `position` | DB column | Order within the `Handbook` |
| `cloned_from_id` | DB column, nullable | Same `Section` in the source `Handbook` (old Vorsemester Gruppierung) |
| `section_entries` | Association | Ordered `SectionEntry`s |

### Behavior Highlights

- One `title`, not DE/EN: a `Section` belongs to one `Handbook`, which has one language.
- Two levels, both can hold modules: a `chapter` with modules directly ("3 Compulsory modules") or a `chapter` with `section`s below ("4 Elective modules" → "4.2 Modules from computer science").
- A `Section` without entries is valid: text‑only sections ("4.1 Module assignment to subject areas" with a table, "4.4 Modules from MSc Physics") and chapter headings above sections.
- A third level ("4.3.1 Bachelor of Mathematics") is `\subsection{…}` inside `intro`, not a record.
- Old trick "Extro of section 2 contains the chapter *Wahlbereich*" is taken over as is and reported by the import; the Dean can turn it into its own `Section` (chapter, no entries).
- **Numbering** is generated, never typed: the editor counts the `\chapter{…}` lines in `Handbook#intro` and numbers the `Section`s on from there, like LaTeX does. In DaCS the intro prints "1 Qualification objectives …" and "2 Model study plan …", so the first `Section` is "3" (see [LaTeX → Numbering](22-latex.md#numbering-in-the-editor)). Typed references go stale (the DaCS text says "Section 2.3" for today's 4.2).
- Deleting a `Section` with entries asks first; it removes the entries, never the `ModuleEdition`s. (Old system blocked delete while non‑empty.)
- Decided: `heading_level` (flat list, chapter / section), confirmed by the real handbook *Informatik MSc DaCS, version 15.07.2026*. Chapters written inside LaTeX text (old way) are taken over as is; headings inside an Extro are listed in the import report.

---

## Handbook::SectionEntry (ActiveRecord Model)
**_A Module's Place in a Section_**

```admonish info "What it represents"
The placement of one `ModuleEdition` at a position in one `Section`.
```

```admonish tip "Think of it as"
- **Library Analogy:** A reading list entry pointing at a book; many reading lists can point at the same book.
- **Comparison:** Plays the role `Registration::Item` plays for registerables: a listing, not the thing itself.
```

| Name/Field | Type/Kind | Description |
|------------|-----------|-------------|
| `section_id` | DB column | Foreign key to the `Section` |
| `module_edition_id` | DB column | Foreign key to the `ModuleEdition` |
| `position` | DB column | Order within the `Section` |

### Behavior Highlights

- A `ModuleEdition` appears at most once per `Handbook` (not only per `Section`).
- **Term guard:** the `ModuleEdition`'s term must equal the `Handbook`'s term.
- Removing an entry never deletes the `ModuleEdition`.


### Usage Scenarios

- **Add a module with an existing `ModuleEdition`:** searching *IAD* in *Informatik BSc 50%, WS 2026/27*: the WS 2026/27 `ModuleEdition` exists (added by BSc 100%), so an entry is created pointing at it.
- **Add a module without a `ModuleEdition`:** none exists for this term; the UI offers "empty" or "copy from previous term" ([EditionCopier](03-module-editions.md#handbookeditioncopier-service-object)), then creates the entry.
- **Move a module:** the entry changes `section_id` and `position`; the `ModuleEdition` is untouched.

---

## ERD

```mermaid
erDiagram
  "Handbook::StudyProgram" ||--o{ "Handbook::Handbook" : "one per term"
  TERM ||--o{ "Handbook::Handbook" : scopes
  "Handbook::Handbook" ||--o{ "Handbook::Section" : contains
  "Handbook::Section" ||--o{ "Handbook::SectionEntry" : orders
  "Handbook::ModuleEdition" ||--o{ "Handbook::SectionEntry" : "listed via"
  "Handbook::Handbook" |o--o{ "Handbook::Handbook" : "cloned_from"
  "Handbook::Section" |o--o{ "Handbook::Section" : "cloned_from"
```

---

## Not Migrated

| Old | Why |
|-----|-----|
| Latex Elemente `Header` / `Footer` | Header → `LatexLayout` (picked per handbook); `\end{document}` in the export template |
| Latex Layout | Same records as Latex Elemente in the old system |
| Gruppierung `Kurz DE/EN` | Only used for sorting (number prefix "01 …", with gaps); replaced by `position`. Decided: the import keeps the **order**, not the numbers; they are not printed (DaCS chapters run 1–5 without gaps) |
| Zusammenstellung position numbers (1, 2, 5, 6, 8, …) | Sort keys with gaps; the import keeps the order as `SectionEntry#position` |
| Gruppierung `Name EN` / `Kurz EN` | One `title` in the `Handbook`'s language |

---

## Database Tables

- `handbook_handbooks` - One per (`StudyProgram`, `Term`), with intro
- `handbook_latex_layouts` - Reusable LaTeX styles, one is the default
- `handbook_sections` - Ordered sections of a `Handbook`
- `handbook_section_entries` - Ordered (`Section`, `ModuleEdition`) placements
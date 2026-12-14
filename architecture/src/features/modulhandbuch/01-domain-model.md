# Domain Model

This chapter summarizes the principal entities; behavioral details live in the referenced chapters.

## Base Data

| Component | Type | Description |
|-----------|------|-------------|
| `Handbook::StudyProgram` | ActiveRecord | Study program variant incl. PO version (e.g., "Informatik BSc 100%", "Informatik BSc 100% alt"); default language, expire date |
| `Handbook::CurriculumModule` | ActiveRecord | Verified, term‑independent module identity: code, sort key, subject area, info, active (old Code: Kurz, Name, Fachgebiet, Info) |
| `Term` | ActiveRecord (MaMpf, reused) | Semester (e.g., WS 2026/27) |
| `Handbook::HeadingSuggestion` | ActiveRecord | Suggested section headings with German and English name; picked text is copied into `Section#title` (see [LaTeX](22-latex.md#headings)) |

## Module Editions

| Component | Type | Description |
|-----------|------|-------------|
| `Handbook::ModuleEdition` | ActiveRecord | One `CurriculumModule` in one `Term`: language, printed name, ECTS, text fields, status (created/checked/published) |
| `Handbook::EditionCopier` | Service | Finds or builds the `ModuleEdition` for a target term from a source one (content copy, status reset, lineage) |

## Handbooks

| Component | Type | Description |
|-----------|------|-------------|
| `Handbook::Handbook` | ActiveRecord | One `StudyProgram` in one `Term`: language, LaTeX intro as typed (title page, TOC, Präambel, Studienverlaufspläne), management title / issue date, ordered sections, status (draft/published) |
| `Handbook::Section` | ActiveRecord | Ordered, titled group inside one `Handbook`, with optional intro / outro |
| `Handbook::LatexLayout` | ActiveRecord | Reusable LaTeX style (`\documentclass` … `\begin{document}`); each `Handbook` picks one; one is the default (see [LaTeX](22-latex.md)) |
| `Handbook::SectionEntry` | ActiveRecord | Ordered link (`Section`, `ModuleEdition`); a `ModuleEdition` appears at most once per `Handbook` |

## Cloning, Export, Access

| Component | Type | Description |
|-----------|------|-------------|
| `Handbook::CloneService` | Service | Copies a `Handbook` into a target term; find‑or‑create `ModuleEdition`s. "Prepare a term" runs it for many programs at once |
| `Handbook::Exporter` | Service | Renders a `Handbook` (draft = all, official = published only) through a template; also single `ModuleEdition`s |
| `HandbookAbility` | Ability (CanCanCan) | Permissions per action; roles see [Roles & Permissions](00c-roles-and-permissions.md) |
| Created / changed | 4 DB columns, no model | Only the final version per term counts; no change log. `created_at/by`, `updated_at/by` (old `tst_create` / `tst_change`) on `ModuleEdition`, `Handbook`, `CurriculumModule`, `StudyProgram`, `LatexLayout`; `Section` / `SectionEntry` touch their `Handbook`. See [History](18-history.md) |

## Old System → New

| Old | New | Note |
|-----|-----|------|
| Code | `CurriculumModule` | |
| Fachgebiet | enum `subject_area` on `CurriculumModule` | 3 fixed values (Mathematik, Informatik, Allgemeine Module); no table editable in the UI needed |
| Modulhandbuch | `StudyProgram` | Term‑independent, like the old one |
| Semester | `Term` (MaMpf) | Start / Ende not needed |
| Modul | `ModuleEdition` | One language instead of DE/EN pairs |
| Gruppierung | `Section` | `heading_level` chapter / section (old "Überschrift in Tex als") |
| Zusammenstellung | `SectionEntry` | |
| Latex Elemente / Layout | `LatexLayout`, `Handbook#intro`, export template | Header → `LatexLayout`, picked per handbook; Intro → `Handbook#intro` as is; Footer → template. See [LaTeX](22-latex.md) |
| Course Cycle | — (dropped) | Old values: other, SS, WS, WS/SS. Not used by the Modul edit form; the Turnus text ("every winter semester") becomes `cycle` on `ModuleEdition` |
| Course Source | derived, no table (not in the old edit form either) | Old values: 01 Admin, 02 Semester‑Copy, 03 erstellt durch Dozent, 04 geändert durch Dozent, 05 Test. Semester‑Copy = `cloned_from` set and not edited since; Admin / Dozent = `updated_by_id` (see [History](18-history.md)); Test = migrated like any other description, listed in the import report ("old source 05 Test") |
| LSF‑Sortierung + LSF fields | — | **TODO: verify if still needed (LSF replaced by heiCO since SoSe 2024). Do not implement.** |
| Abfragen | — | Dropped (decided: framework feature, stored query list empty); filters + CSV export instead |
| Git Export | Dropped | Header → `LatexLayout`, Footer → export template; see [History](18-history.md) |

## Linking Concepts

```admonish info "What are linking concepts?"
These are the points where the handbook touches existing MaMpf models. The handbook is deliberately loosely coupled: it reuses `Term` and `User`, and nothing else.
```

| Domain Model | Links To | Via | Purpose |
|--------------|----------|-----|---------|
| `Term` | `ModuleEdition` | `belongs_to :term` | Scope a `ModuleEdition` to a semester |
| `Term` | `Handbook` | `belongs_to :term` | Scope a `Handbook` to a semester |
| `User` | Permissions | `HandbookAbility` | Roles, see [Roles & Permissions](00c-roles-and-permissions.md) |
| `User` | `ModuleEdition` | `responsible_user_id` (nullable) | Lecturer assigned to a description. Access check is a user id match, not a role (see [Roles & Permissions](00c-roles-and-permissions.md)) |
| `Lecture` | `ModuleEdition` | none (future, optional) | Link a `ModuleEdition` to the lecture that teaches it |

**Example Flows:**

1. **Build a handbook:** `StudyProgram` + `Term` → `Handbook` (intro) → `Section`s → `SectionEntry` linking a `ModuleEdition` (found or created for `CurriculumModule` + `Term`)
2. **Publish:** `ModuleEdition` status created / checked → published (release right, see [Roles & Permissions](00c-roles-and-permissions.md)); `Handbook` draft → published
3. **Next term:** "Prepare a term" runs `CloneService` per program: copies `Handbook` + `Section`s, finds or creates `ModuleEdition`s in the target term, rebuilds `SectionEntry`s
4. **Export:** `Exporter` walks the handbook's `LatexLayout` → intro → sections → entries → `ModuleEdition`s in order, filters by status, fills the template

## High-Level ERD (Simplified)

```mermaid
erDiagram
    STUDY_PROGRAM ||--o{ HANDBOOK : "has per term"
    TERM ||--o{ HANDBOOK : scopes
    TERM ||--o{ MODULE_EDITION : scopes
    CURRICULUM_MODULE ||--o{ MODULE_EDITION : "described per term by"
    HANDBOOK ||--o{ SECTION : contains
    SECTION ||--o{ SECTION_ENTRY : orders
    MODULE_EDITION ||--o{ SECTION_ENTRY : "listed via"
    HANDBOOK |o--o{ HANDBOOK : "cloned_from"
    SECTION |o--o{ SECTION : "cloned_from"
    MODULE_EDITION |o--o{ MODULE_EDITION : "cloned_from"
```

```admonish note "One ModuleEdition, many Handbooks"
A `ModuleEdition` is shared by every `Handbook` of its term that lists it (e.g., Informatik BSc 100% and BSc 50% both list *IAD, WS 2026/27*). Editing it changes all of them. This is intended and is the reason cloning uses find‑or‑create (see [Cloning](16-cloning.md)).
```

See details:

- [Base Data](02-base-data.md)
- [Module Editions](03-module-editions.md)
- [Handbooks](04-handbooks.md)
- [Cloning](16-cloning.md)
- [Export](17-export.md)
- [Integrity & Invariants](08-integrity-and-invariants.md)
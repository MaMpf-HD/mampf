# Domain Model

* The principal entities in one place
* Behavior: in the referenced chapters

## Base Data

| Component | Type | Description |
|-----------|------|-------------|
| `Handbook::HandbookSeries` | ActiveRecord | Stable parent of a program's handbooks, one per program + PO version (e.g., "Informatik BSc 100%", "Informatik BSc 100% alt"); default language, expire date. Old Modulhandbuch |
| `Handbook::CurriculumModule` | ActiveRecord | Verified, term‑independent module identity: code, sort key, subject area, info, active (old Code: Kurz, Name, Fachgebiet, Info) |
| `Term` | ActiveRecord (MaMpf, reused) | Semester (e.g., WS 2026/27) |
| `Handbook::HeadingSuggestion` | ActiveRecord | Suggested section headings with German and English name; picked text is copied into `Section#title` (see [LaTeX](22-latex.md#headings)) |

## Module Editions

| Component | Type | Description |
|-----------|------|-------------|
| `Handbook::ModuleEdition` | ActiveRecord | One `CurriculumModule` in one `Term`: language, printed name, ECTS, text fields, status (created/checked/published) |
| `Handbook::EditionCopier` | Service | Finds or builds the `ModuleEdition` for a target term from a source one (copies everything incl. status, sets `cloned_from`) |

## Handbooks

| Component | Type | Description |
|-----------|------|-------------|
| `Handbook::Handbook` | ActiveRecord | One `HandbookSeries` in one `Term`: language, LaTeX intro as typed (title page, TOC, Präambel, Studienverlaufspläne), management title / issue date, ordered sections, status (draft/published) |
| `Handbook::Section` | ActiveRecord | Ordered, titled group inside one `Handbook`, with optional intro / outro |
| `Handbook::LatexLayout` | ActiveRecord | Reusable LaTeX style (`\documentclass` … `\begin{document}`); each `Handbook` picks one; one is the default (see [LaTeX](22-latex.md)) |
| `Handbook::SectionEntry` | ActiveRecord | Ordered link (`Section`, `ModuleEdition`); a `ModuleEdition` appears at most once per `Handbook` |

## Cloning, Export, Access

| Component | Type | Description |
|-----------|------|-------------|
| `Handbook::CloneService` | Service | Copies a `Handbook` into a target term; find‑or‑create `ModuleEdition`s. "Prepare a term" runs it for many programs at once |
| `Handbook::Exporter` | Service | Renders a `Handbook` (draft = all, official = published only) through a template; also single `ModuleEdition`s |
| `HandbookAbility` | Ability (CanCanCan) | Permissions per action; roles see [Roles & Permissions](00c-roles-and-permissions.md) |
| Created / changed | 4 DB columns, no model | `created_at/by`, `updated_at/by`; no change log. See [History](18-history.md) |

## Old System → New

* Entity level only; field mapping and import rules: [Migration](23-migration.md)

| Old | New |
|-----|-----|
| Code | `CurriculumModule` |
| Fachgebiet (table) | enum `subject_area` on `CurriculumModule` |
| Modulhandbuch | `HandbookSeries` (term‑independent, like the old one) |
| Semester | MaMpf `Term` |
| — (only a selector pair Modulhandbuch → Semester) | `Handbook` |
| Modul | `ModuleEdition` (one language instead of DE/EN pairs) |
| Gruppierung | `Section` |
| Zusammenstellung | `SectionEntry` |
| Latex Elemente Header / Intro / Footer | `LatexLayout` / `Handbook#intro` / export template ([LaTeX](22-latex.md)) |
| Course Cycle, Course Source, LSF‑Sortierung, Abfragen, Git Export | dropped or derived ([Migration → Not migrated](23-migration.md#not-migrated)) |

## Linking Concepts

```admonish info "What are linking concepts?"
* Where the handbook touches existing MaMpf models
* Loosely coupled on purpose: `Term`, `User`, the role system (boolean flag on `User` + CanCanCan ability); nothing else
```

| Domain Model | Links To | Via | Purpose |
|--------------|----------|-----|---------|
| `Term` | `ModuleEdition` | `belongs_to :term` | Scope a `ModuleEdition` to a semester |
| `Term` | `Handbook` | `belongs_to :term` | Scope a `Handbook` to a semester |
| `User` | Permissions | new flag `users.dean_of_studies` + `HandbookAbility` | Role, like the existing `admin` / `deans_office` flags, see [Roles & Permissions](00c-roles-and-permissions.md) |
| `User` | `ModuleEdition` | `responsible_user_id` (nullable) | Lecturer assigned to a description. Access check is a user id match, not a role (see [Roles & Permissions](00c-roles-and-permissions.md)) |
| `Lecture` | `ModuleEdition` | none (future, optional) | Link a `ModuleEdition` to the lecture that teaches it |

**Example flows**

1. **Build a handbook**
   * `HandbookSeries` + `Term` → `Handbook` (intro) → `Section`s → `SectionEntry`
   * entry links a `ModuleEdition`, found or created for `CurriculumModule` + `Term`
2. **Publish**
   * `ModuleEdition`: created / checked → published (release right, [Roles & Permissions](00c-roles-and-permissions.md))
   * `Handbook`: draft → published
3. **Next term**: "Prepare a term" runs `CloneService` per program
   * copies `Handbook` + `Section`s
   * finds or creates `ModuleEdition`s in the target term
   * rebuilds `SectionEntry`s
4. **Export**: `Exporter` walks `LatexLayout` → intro → sections → entries → editions in order
   * filters by status, fills the template

## High-Level ERD (Simplified)

```mermaid
erDiagram
    HANDBOOK_SERIES ||--o{ HANDBOOK : "has per term"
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
* Shared by every `Handbook` of its term that lists it (BSc 100% and BSc 50% both list *IAD, WS 2026/27*)
* Editing it changes all of them: intended
* → the reason cloning uses find‑or‑create ([Cloning](16-cloning.md))
```

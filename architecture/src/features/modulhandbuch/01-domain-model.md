# Domain Model

* The big picture: all entities on one page
* Fields and behavior: in the sub‑chapters
* Old → new mapping: [Old Handbook System](00b-old-handbook-overview.md#how-a-handbook-is-stored) (entities), [Migration](23-migration.md) (fields)

## Stable vs. per term

```mermaid
flowchart LR
    A1[Handbook Series] --> C[Handbooks];
    A2[Curriculum Modules] --> B[Module Editions];
    B --> C;
    C --> D[Review & Publishing];
    D --> E[Export / Public pages];
    C --> F[Cloning];
    F --> C;
```

| Stable (term‑independent) | Per term | Old system |
|---|---|---|
| `HandbookSeries`: one per program + PO | `Handbook`: one per series and term | Modulhandbuch → (Modulhandbuch, Semester) |
| `CurriculumModule`: one per code | `ModuleEdition`: one per module and term | Code → Modul |

* Never changes between terms (code, subject area, program name) → stable record
* Everything else → per‑term record; earlier terms never change

## ERD

```mermaid
erDiagram
    HANDBOOK_SERIES ||--o{ HANDBOOK : "one per term"
    TERM ||--o{ HANDBOOK : scopes
    TERM ||--o{ MODULE_EDITION : scopes
    CURRICULUM_MODULE ||--o{ MODULE_EDITION : "one per term"
    LATEX_LAYOUT ||--o{ HANDBOOK : "used by"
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

## Entities

| Component | Type | Description | Details |
|---|---|---|---|
| `Handbook::HandbookSeries` | ActiveRecord | Stable parent of a program's handbooks, one per program + PO version ("Informatik BSc 100%", "… alt"); default language, expire date | [Base Data](02-base-data.md) |
| `Handbook::CurriculumModule` | ActiveRecord | Verified, term‑independent module identity: code, sort key, subject area, info, active | [Base Data](02-base-data.md) |
| `Term` | ActiveRecord (MaMpf) | Semester (e.g., WS 2026/27), reused | [Base Data](02-base-data.md#term-mampf-reused) |
| `Handbook::ModuleEdition` | ActiveRecord | One module in one term: language, printed name, ECTS, text fields, status (created / checked / published) | [Module Editions](03-module-editions.md) |
| `Handbook::Handbook` | ActiveRecord | One series in one term: language, LaTeX intro, management title / issue date, status (draft / published) | [Handbooks](04-handbooks.md) |
| `Handbook::Section` | ActiveRecord | Ordered, titled group inside one handbook (chapter / section), optional intro / outro | [Handbooks](04-handbooks.md) |
| `Handbook::SectionEntry` | ActiveRecord | Ordered link (`Section`, `ModuleEdition`); an edition at most once per handbook | [Handbooks](04-handbooks.md) |
| `Handbook::LatexLayout` | ActiveRecord | Reusable LaTeX style (`\documentclass` … `\begin{document}`); one default | [LaTeX](22-latex.md#handbooklatexlayout) |
| `Handbook::HeadingSuggestion` | ActiveRecord ⚑ | Suggested section headings (DE / EN); maybe not needed | [LaTeX](22-latex.md#headings) |
| `Handbook::EditionCopier` | Service | Finds or builds the edition for a target term (copies everything incl. status, sets `cloned_from`) | [Module Editions](03-module-editions.md#handbookeditioncopier-service-object) |
| `Handbook::CloneService` | Service | Copies a handbook into a target term, one transaction; "Prepare a term" runs it per program | [Cloning](16-cloning.md) |
| `Handbook::Exporter` | Service | Renders a handbook (draft = `checked` + `published`, official = `published` only) or one edition through a template | [Export](17-export.md) |
| `HandbookAbility` | Ability (CanCanCan) | Permissions per action | [Roles & Permissions](00c-roles-and-permissions.md) |
| Created / changed | 4 DB columns, no model | `created_at/by`, `updated_at/by`; no change log | [History](18-history.md) |

## Reused from MaMpf

* Loosely coupled on purpose: `Term`, `User`, the role system; nothing else ([Base Data → Not reused](02-base-data.md#not-reused-from-mampf))

| MaMpf model | Links to | Via | Purpose |
|---|---|---|---|
| `Term` | `ModuleEdition`, `Handbook` | `belongs_to :term` | Scope to a semester |
| `User` | permissions | new flag `users.dean_of_studies` + `HandbookAbility` | Role, like the existing `admin` / `deans_office` flags |
| `User` | `ModuleEdition` | `responsible_user_id` (nullable) | Assigned lecturer; a user id match, not a role |
| `User` | main records | `created_by_id`, `updated_by_id` | Created / last changed by |
| `Lecture` | `ModuleEdition` | none (future, optional) | Link to the lecture that teaches it ([Future Extensions](09-future-extensions.md#link-to-mampf-lecture)) |

# Domain Model

* Fields and behavior: in the sub‑chapters

## Stable vs. per term

| Stable (term‑independent) | Per term | Old system |
|---|---|---|
| `HandbookSeries`: one per program + PO | `Handbook`: one per series and term | Modulhandbuch → (Modulhandbuch, Semester) |
| `CurriculumModule`: one per code | `ModuleEdition`: one per module and term | Code → Modul |

* **`HandbookSeries` = one study program + one PO** (Prüfungsordnung, examination regulations), over all terms
   * e.g. "Informatik BSc 100%" (new PO) and "Informatik BSc 100% alt" (old PO): two series
   * a new PO → a new `HandbookSeries`, never a change to an existing one
   * old and new PO can run in the same term: two handbooks for one program
* **`Handbook` = one `HandbookSeries` + one `Term`**, e.g. "Informatik BSc 100% alt, SoSe 2023"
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

```admonish decision "One ModuleEdition, many Handbooks"
* Shared by every `Handbook` of its term that lists it (BSc 100% and BSc 50% both list *IAD, WS 2026/27*)
* Editing it changes all of them: intended
* → the reason cloning uses find‑or‑create ([Cloning](16-cloning.md))
```

## Entities

**Data**

| Model | Description | Details |
|---|---|---|
| `ModuleHandbook::HandbookSeries` | Stable parent of a series' handbooks, one per program + PO ("Informatik BSc 100%", "… alt"); default language, expire date | [Base Data](02-base-data.md) |
| `ModuleHandbook::CurriculumModule` | Verified, term‑independent module identity: code, sort key, subject area, internal title, info, active | [Base Data](02-base-data.md) |
| `Term` (MaMpf) | Semester (e.g., WS 2026/27), reused | [Base Data](02-base-data.md#term-mampf-reused) |
| `ModuleHandbook::ModuleEdition` | One module in one term: printed name, teaching language, ECTS, text fields, status (created / checked / published) | [Module Editions](03-module-editions.md) |
| `ModuleHandbook::Handbook` | One series in one term: language, LaTeX intro, management title / issue date | [Handbooks](04-handbooks.md) |
| `ModuleHandbook::Section` | Ordered, titled group inside one handbook (chapter / section), optional intro / outro; title suggested from a fixed list in code | [Handbooks](04-handbooks.md) |
| `ModuleHandbook::SectionEntry` | Ordered link (`Section`, `ModuleEdition`); an edition at most once per handbook | [Handbooks](04-handbooks.md) |
| `ModuleHandbook::LatexLayout` | Reusable LaTeX style (`\documentclass` … `\begin{document}`); one default | [LaTeX](22-latex.md#modulehandbooklatexlayout) |

* All main records carry created / changed (who, when): 4 DB columns, no model, no change log ([History](18-history.md))

**Services & permissions**

| Component | Type | Description | Details |
|---|---|---|---|
| `ModuleHandbook::EditionCopier` | Service | Finds or builds the edition for a target term (copies everything incl. status, sets `cloned_from`) | [Module Editions](03-module-editions.md#modulehandbookeditioncopier-service-object) |
| `ModuleHandbook::CloneService` | Service | Copies a handbook into a target term, one transaction; "Prepare a term" runs it per program | [Cloning](16-cloning.md) |
| `ModuleHandbook::Exporter` | Service | Renders a handbook (All, Checked, Official) or one edition through a template; `.tex` and `.typ` source | [Export](17-export.md) |
| `HandbookAbility` | Ability (CanCanCan) | Permissions per action; no override for MaMpf admins | [Roles & Permissions](00c-roles-and-permissions.md) |

## Reused from MaMpf

* Loosely coupled on purpose: `Term`, `User`, the role system; nothing else

| MaMpf model | Links to | Via | Purpose |
|---|---|---|---|
| `Term` | `ModuleEdition`, `Handbook` | `belongs_to :term` | Scope to a semester |
| `User` | permissions | new flag `users.dean_of_studies` + `HandbookAbility` | Role, like the existing `admin` / `deans_office` flags |
| `User` | `ModuleEdition` | `responsible_user_id` (nullable) | Assigned lecturer; a user id match, not a role |
| `User` | main records | `created_by_id`, `updated_by_id` | Created / last changed by |
| `Lecture` | `ModuleEdition` | none (future, optional) | Link to the lecture that teaches it ([Future Extensions](09-future-extensions.md#link-to-mampf-lecture)) |

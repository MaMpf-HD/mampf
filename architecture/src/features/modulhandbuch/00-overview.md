# Overview

* **Modulhandbuch** (module handbook): the official catalog of a study program for one term
   * which modules are offered, grouped into sections
   * one description per module (content, ECTS, cycle, prerequisites, …)
   * published as a **PDF**; public web pages ⚑ not decided ([Public Pages](19-public-pages.md))

## Why a rebuild

```admonish old "Today: a separate legacy system"
* the same screens duplicated per role tab (Course, StudDekanin, Modulhandbuch, Dozent)
* every module field twice (DE + EN), usually only one filled
* the semester copy duplicates everything, with no record of where it came from
* LaTeX layout mixed with the data
```

```admonish new "New: inside MaMpf"
* one screen per thing; roles decide what is shown
* reuses MaMpf's `Term`, `User` and role system
* export templates separate from the data
```

## Scope

* master data (study programs, curriculum modules), per-term module descriptions
* handbook assembly, review & release, cloning to the next term
* PDF export; public pages ⚑
* migration of the old data
* what exactly must be built: [Requirements](00a-requirements.md)

## The new model in short

* Picture and all entities: [Domain Model](01-domain-model.md)

1. **Base data**: `HandbookSeries`, `CurriculumModule`, MaMpf `Term` ([Base Data](02-base-data.md))
   * `HandbookSeries` = one study program under one PO (Prüfungsordnung, examination regulations); a new PO → a new series
2. **Module descriptions** per term: `ModuleEdition` ([Module Editions](03-module-editions.md))
3. **Handbook** per series and term: `Handbook` → `Section` → `SectionEntry` ([Handbooks](04-handbooks.md))

## Design tenets

* **Reused from MaMpf**
   * `Term`
   * `User`: login, assigned lecturer, created / changed by
   * role system: a new role `dean_of_studies` ([Roles & Permissions](00c-roles-and-permissions.md))
   * future: link a `ModuleEdition` to a `Lecture` ([Future Extensions](09-future-extensions.md))
* **Stable vs. per term**, the same pattern twice
   * `HandbookSeries` → `Handbook` per term
   * `CurriculumModule` → `ModuleEdition` per term
   * never changes between terms (code, subject area) → `CurriculumModule`; everything else → `ModuleEdition`
* **Descriptions are shared**
   * a module's description for a term lives in `ModuleEdition`; handbooks only reference it
   * a `Handbook` reaches its editions only via `Section` → `SectionEntry`
* **Copies keep lineage**
   * `cloned_from` instead of overwriting history
   * cloning: one transaction, find‑or‑create descriptions
   * a second clone into the same (series, term) is blocked ([Cloning](16-cloning.md) C6)
* **Export format** is a template choice, not a data concern

## How to read this chapter

* Audience: developers
* Old‑system examples and observations are kept on purpose: they are the evidence behind each decision

```admonish tip "Boxes used in this chapter"
* `old`: how the old system does it (the evidence)
* `new`: what the new system does instead
* `decision`: a settled choice; ⚑ marks one still open
```

| If you want to… | Read |
|---|---|
| know what must be built | [Requirements](00a-requirements.md) |
| understand the new design | [Domain Model](01-domain-model.md) and its sub-chapters |
| know how the old system works | [Old Handbook System](00b-old-handbook-overview.md), [All Screens](20-old-handbook-system-all-screens.md) |
| see who can do what | [Roles & Permissions](00c-roles-and-permissions.md), [Screen Mapping](21-screen-mapping.md) |
| follow a task step by step | [End-to-End Workflow](10-end-to-end-workflow.md) (11–19) |
| know how old data is imported | [Migration](23-migration.md) |
| click through the screens | [Screen Mapping → mockups](21-screen-mapping.md#screens-and-mockups) |

# Requirements

* What the new handbook **must** do, independent of how it is designed
* Priorities:
   * **MUST**: v1 is not usable without it
   * **SHOULD**: planned for v1, can slip
   * **COULD**: nice to have
   * **WON'T**: decided against for v1 (kept here so it is not asked again)
* Source:
   * *old*: the old system does it ([Old Handbook System](00b-old-handbook-overview.md))
   * *staff*: asked for by the Studiendekanat
   * *decision*: decided while designing
   * *new*: improvement over the old system
* ⚑ = not confirmed yet, see [To Verify](pending-thing-need-to-verify.md)

## General

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-GE-1 | MUST | Runs inside MaMpf; reuses `Term`, `User` and the role system, nothing else | decision | [Overview](00-overview.md#design-tenets) |
| R-GE-2 | MUST | One screen per thing; the role decides which actions are shown (no per‑tab copies) | new | [Roles & Permissions](00c-roles-and-permissions.md) |
| R-GE-3 | MUST | UI in German and English (MaMpf convention) | decision | – |
| R-GE-4 | MUST | Created / last changed (who, when) on every main record; no change log | staff | [History](18-history.md) |
| R-GE-5 | WON'T | Raw SQL queries (old Abfragen) | decision | [Migration → Not migrated](23-migration.md#not-migrated) |

## Base data

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-BD-1 | MUST | Manage study programs per PO version (name, short name, default language, expire date) | old | [Base Data](02-base-data.md), [flows](11-base-data.md) |
| R-BD-2 | MUST | An expired program is not offered for new terms; its handbooks stay readable and public | old | [Base Data](11-base-data.md) P3 |
| R-BD-3 | MUST | Manage curriculum modules (code, sort key, subject area, info), term‑independent | old | [Base Data](02-base-data.md) |
| R-BD-4 | MUST | Deactivate / reactivate a module; inactive = hidden in "Add module", existing handbooks keep it | new | [Base Data](11-base-data.md) F3 |
| R-BD-5 | MUST | A code is locked once the module has descriptions; a rename = a new module | decision | [Base Data](11-base-data.md) F2, F5 |
| R-BD-6 | MUST | No delete of a program / module that is still used; expire / deactivate instead | old | [Base Data](11-base-data.md) F4, P5 |
| R-BD-7 | SHOULD | Create a module inline from the handbook editor | new | [Base Data](11-base-data.md) F1b |
| R-BD-8 | MUST | Reusable LaTeX layouts; each handbook picks one; one default | new | [LaTeX](22-latex.md#handbooklatexlayout) |
| R-BD-9 | WON'T | Lookup tables editable in the UI (Fachgebiet, Course Cycle, Course Source) | decision | [Migration](23-migration.md#base-data) |
| R-BD-10 | WON'T | "Copy a Code"; add *Duplicate* only if staff use it for program variants | decision | [Base Data](11-base-data.md) |
| R-BD-11 | WON'T ⚑ | LSF‑Sortierung and LSF fields, until confirmed still needed | decision | [To Verify](pending-thing-need-to-verify.md) §3 |

## Module descriptions

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-DE-1 | MUST | One description per module and term, shared by every handbook of that term | old | [Module Editions](03-module-editions.md) |
| R-DE-2 | MUST | Editing a description for one term never changes another term | old | [Module Editions](03-module-editions.md) |
| R-DE-3 | MUST | All old fields (LV‑Nr., ECTS as free text, 13 text fields, Kürzel), every one optional | old | [Module Editions](03-module-editions.md#handbookmoduleedition-activerecord-model) |
| R-DE-4 | MUST | One language per description ⚑ (staff not asked yet; old data and DaCS support it) | decision | [Module Editions](03-module-editions.md) |
| R-DE-5 | MUST | Before saving a description, show every handbook it changes ("Used in") | new | [Description Editing](13-description-editing.md) D3 |
| R-DE-6 | SHOULD | Compare a description with the previous term (word diff) | new | [Description Editing](13-description-editing.md) D4 |
| R-DE-7 | SHOULD | Preview as printed; single module PDF | old | [Description Editing](13-description-editing.md) D6 |
| R-DE-8 | SHOULD | Quick edit in a side panel from the handbook editor, plus a full page | new | [Description Editing](13-description-editing.md) D1 |
| R-DE-9 | MUST | Internal fields (responsible, remarks) are never exported | old | [Module Editions](03-module-editions.md) |
| R-DE-10 | MUST | Create a description without a handbook (*New description*), empty or copied from an earlier term | old | [Descriptions List](15-descriptions-list.md) |
| R-DE-11 | MUST | Descriptions list over all terms with filters (term, program, subject area, language, status, source, in no handbook) | old | [Descriptions List](15-descriptions-list.md) |
| R-DE-12 | SHOULD | Choose extra columns; filters and columns kept in the URL | old | [Descriptions List](15-descriptions-list.md) L4 |
| R-DE-13 | MUST | CSV export of the current list | old | [Descriptions List](15-descriptions-list.md) L5 |
| R-DE-14 | MUST | Delete a description only when it is in no handbook (also in bulk) | decision | [Descriptions List](15-descriptions-list.md) L7 |
| R-DE-15 | SHOULD | Filter "what changed since cloning" (source: new / copied unchanged / edited) | old | [History](18-history.md#course-source) |

## Handbooks

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-HB-1 | MUST | One handbook per program and term, with ordered sections and ordered modules | old | [Handbooks](04-handbooks.md) |
| R-HB-2 | MUST | Sections with heading level chapter / section, optional intro / outro text, also without modules | old | [Handbooks](04-handbooks.md#handbooksection-activerecord-model) |
| R-HB-3 | MUST | Handbook intro as LaTeX (title page, TOC, Präambel, Studienverlaufspläne), taken over as is | old | [LaTeX](22-latex.md) |
| R-HB-4 | MUST | Add a module by search: link the existing description, copy from an earlier term, or start empty | old | [Handbook Building](12-handbook-building.md) H8 |
| R-HB-5 | MUST | Reorder sections and modules by drag and drop; no typed sort keys | new | [Handbook Building](12-handbook-building.md) H6, H9 |
| R-HB-6 | SHOULD | "Move to…" menu besides drag (handbooks have 40–50 entries) | new | [Handbook Building](12-handbook-building.md) H9 |
| R-HB-7 | SHOULD | Sections edited inline in the editor | new | [Handbook Building](12-handbook-building.md) H6 |
| R-HB-8 | MUST | Section numbers in the editor match the PDF; never typed | new | [LaTeX](22-latex.md#numbering-in-the-editor) |
| R-HB-9 | MUST | Removing a module or section never deletes a description | decision | [Handbooks](04-handbooks.md) |
| R-HB-10 | MUST | Published handbooks stay editable (banner "changes are visible immediately"); only delete is blocked | decision | [Handbook Building](12-handbook-building.md) H3 |

## Review & publish

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-RP-1 | MUST | Description status `created` / `checked` / `published`, set by hand, any order | old | [Review & Publish](14-review-and-publish.md) |
| R-RP-2 | MUST | Only the Dean of Studies sets the status; `published` needs the release right | old | [Roles & Permissions](00c-roles-and-permissions.md) |
| R-RP-3 | MUST | Saving never changes the status | old | [Review & Publish](14-review-and-publish.md) |
| R-RP-4 | MUST | Set the status in bulk from the descriptions list | new | [Review & Publish](14-review-and-publish.md) R2 |
| R-RP-5 | MUST | Handbook status `draft` / `published`, independent of description status | new | [Review & Publish](14-review-and-publish.md) |
| R-RP-6 | MUST | Issue date required before publishing a handbook | new | [Review & Publish](14-review-and-publish.md) R4 |
| R-RP-7 | MUST | Unpublished descriptions do not block publishing a handbook; they are listed and left out | decision | [Review & Publish](14-review-and-publish.md) R4 |
| R-RP-8 | SHOULD | Publish all handbooks of a term at once | new | [Review & Publish](14-review-and-publish.md) R6 |
| R-RP-9 | MUST | `checked` descriptions go into the draft PDF; `created` ones only as a "not checked yet" line | decision | [Review & Publish](14-review-and-publish.md#what-each-status-does) |
| R-RP-10 | WON'T | Enforced workflow (fixed order, reset on edit) | decision | [Future Extensions](09-future-extensions.md#enforced-review-workflow) |

## Cloning

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-CL-1 | MUST | Prepare a term: copy all handbooks of all active programs in one step ("select semester, all cloned") | staff | [Cloning](16-cloning.md) C1 |
| R-CL-2 | MUST | A clone copies everything as it is (incl. inactive modules, status); only the term changes | decision | [Cloning](16-cloning.md) |
| R-CL-3 | MUST | Descriptions that exist in the target term are reused, never overwritten | decision | [Module Editions](03-module-editions.md#handbookeditioncopier-service-object) |
| R-CL-4 | MUST | A second handbook for the same program and term is blocked | decision | [Cloning](16-cloning.md) C6 |
| R-CL-5 | MUST | One failed program does not stop the others; retry per program | decision | [Cloning](16-cloning.md) C1 |
| R-CL-6 | SHOULD | Choose some programs only; choose the source term (bridge a skipped term) | new | [Cloning](16-cloning.md) C2 |
| R-CL-7 | SHOULD | Clone a single handbook; new handbook cloned from another program (new PO) | new | [Cloning](16-cloning.md) C3, C4 |
| R-CL-8 | SHOULD | "Check the new term": list inactive / empty entries, remove or swap with one click | new | [Cloning](16-cloning.md) C8 |

## Export

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-EX-1 | MUST | PDF made with LaTeX, same layout as today | old | [Export](17-export.md), [LaTeX](22-latex.md) |
| R-EX-2 | MUST | Draft PDF (`checked` + `published`, watermark) and official PDF (`published` only) | old | [Export](17-export.md) E1, E2 |
| R-EX-3 | MUST | Single module PDF, labels in the module's language | old | [Export](17-export.md) E3 |
| R-EX-4 | MUST | Check that every module renders; name the failing module and field | old | [Export](17-export.md) E4 |
| R-EX-5 | MUST | A failed export never returns a half PDF; it lists the failing modules | new | [Export](17-export.md) E6 |
| R-EX-6 | MUST | Download the `.tex` source (compiles on its own) | old | [Export](17-export.md) E5 |
| R-EX-7 | SHOULD | Official PDF of a draft handbook as a preview for the Dean | new | [Export](17-export.md) E2 |
| R-EX-8 | WON'T | Export snapshots (reproduce an issued PDF) | decision | [Future Extensions](09-future-extensions.md#export-snapshots) |

## Public pages

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-PU-1 | MUST | Published handbooks and descriptions readable without login (page, embeddable fragment, JSON) | old | [Public Pages](19-public-pages.md) |
| R-PU-2 | MUST | Unreleased content is never visible without login (old `draft=1` hole closed) | new | [Roles & Permissions](00c-roles-and-permissions.md#changes-against-the-old-system) |
| R-PU-3 | MUST | Stable URLs by `short_name` and `code`, not database ids | new | [Public Pages](19-public-pages.md) |
| R-PU-4 | MUST | Without a term: the newest **published** term | new | [Public Pages](19-public-pages.md) |
| R-PU-5 | MUST ⚑ | Old script links keep working (redirects); list of external sites still needed | old | [To Verify](pending-thing-need-to-verify.md) §7 |
| R-PU-6 | WON'T | `l=` and `encoding=` parameters (one language per module, UTF‑8 only) | decision | [Public Pages](19-public-pages.md) |
| R-PU-7 | ⚑ | Look of the public pages | – | [To Verify](pending-thing-need-to-verify.md) §9 |

## Roles

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-RO-1 | MUST | One role `dean_of_studies` runs everything | decision | [Roles & Permissions](00c-roles-and-permissions.md) |
| R-RO-2 | MUST | The assigned lecturer edits the text of their own descriptions while not `published` | old | [Roles & Permissions](00c-roles-and-permissions.md) |
| R-RO-3 | MUST | Lecturers see only their own descriptions and which handbooks use them; no handbook screens | decision | [Roles & Permissions](00c-roles-and-permissions.md#changes-against-the-old-system) |
| R-RO-4 | WON'T ⚑ | Lecturers create or delete descriptions | decision | [Future Extensions](09-future-extensions.md#lecturers-create-descriptions) |
| R-RO-5 | WON'T | Read‑only viewer role (Prüfungsamt etc.); public pages cover it | decision | [Roles & Permissions](00c-roles-and-permissions.md#why-one-role-is-enough) |

## Migration

| ID | Prio | Requirement | Source | Designed in |
|---|---|---|---|---|
| R-MI-1 | MUST | Import all old data (all codes, programs, terms, descriptions, handbooks, LaTeX) as it is | decision | [Migration](23-migration.md) |
| R-MI-2 | MUST | An import report lists everything the Dean should check | new | [Migration](23-migration.md) |
| R-MI-3 | MUST | Running the import again gives the same result | decision | [Migration](23-migration.md) |
| R-MI-4 | MUST ⚑ | Migrate the description status (old storage location unknown) | old | [To Verify](pending-thing-need-to-verify.md) §2 |
| R-MI-5 | MUST | Same module with different text in two programs of a term is resolved before import | decision | [Migration](23-migration.md) |

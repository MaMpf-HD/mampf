# Mockups

Clickable HTML mockups of the new Modulhandbuch screens. Use **Log in as** in the header to act as a mock user (Dean of Studies, assigned lecturer, other user, not logged in). The choice is kept across pages; what each one sees comes from [`permissions.json`](../../mock_data/modulhandbuch/permissions.json), see [Roles & Permissions](00c-roles-and-permissions.md). The data comes from the old system; the people's names are made up.

Start page with all screens: [All screens](../../mockups/modulhandbuch/index.html)

## Handbooks

| Screen | Description |
|---|---|
| [Handbooks list](../../mockups/modulhandbuch/handbooks-list.html) | All handbooks (study program × term) with filters and status. Entry point for *New handbook* and *Prepare a term* (clone many programs into the next term). |
| [Handbook editor](../../mockups/modulhandbuch/handbook-editor.html) | Build one handbook: ordered sections and their module entries (drag, move, remove, add via find‑or‑create). Intro block (old Latex Element Intro, LaTeX source; section numbers continue after its chapters). Also check render, publish, export and public link. |

## Module descriptions (Module Editions)

| Screen | Description |
|---|---|
| [Descriptions list](../../mockups/modulhandbuch/descriptions-list.html) | All module descriptions of a term with filters (incl. source and "in no handbook"), status chips and column chooser. New description (as the old `Neu`), bulk status change, delete and CSV export. |
| [Description edit](../../mockups/modulhandbuch/description-edit.html) | Edit one module description: all fields, compare with the previous term, preview as printed. Shows status, the handbooks that use it, and who changed it last. |

## Master data

| Screen | Description |
|---|---|
| [Curriculum modules](../../mockups/modulhandbuch/master-data-modules.html) | List and search the term‑independent module identities (code, title, subject area). Create a new one, also straight from an empty search. |
| [Curriculum module detail](../../mockups/modulhandbuch/curriculum-module-detail.html) | One curriculum module: locked code, deactivate / reactivate, its descriptions per term. |
| [Study programs](../../mockups/modulhandbuch/master-data-programs.html) | List of study programs (program + PO version) with an expired filter. Create a new one. |
| [Study program detail](../../mockups/modulhandbuch/study-program-detail.html) | One study program: set expire date, short name warning, its handbooks per term. |
| [LaTeX layouts](../../mockups/modulhandbuch/master-data-layouts.html) | Reusable LaTeX layouts (old Header): list, edit source, duplicate, set default, delete if unused; warns how many handbooks use it. |

## Public pages

| Screen | Description |
|---|---|
| [Public handbook page](../../mockups/modulhandbuch/public-handbook.html) | Published handbook without login: term selector, about, table of contents, download of the official PDF. |
| [Public module page](../../mockups/modulhandbuch/public-module.html) | A single published module description as the public sees it. |

## Migration

| Screen | Description |
|---|---|
| [Import report](../../mockups/modulhandbuch/import-report.html) | Result of importing the old system: record counts and flagged records grouped by reason, with resolve / repeat import. |

# Flows & Screens: Review & Release

* Release is a **status flag** on the description (`ModuleEdition.status`), nothing more
* Handbook status (`draft` / `published`): not decided, preferred not to have; not built ([Requirements](00a-requirements.md#handbooks) R-HB-11)

| Flag | On | Values | Means |
|---|---|---|---|
| Description status | `ModuleEdition.status` | `created` / `checked` / `published` | How far the text is; decides which PDF it is in ([below](#what-each-status-does)) |

```admonish decision "Release is a separate right"
* Description status: a manual flag; nothing changes it automatically, saving keeps it
* `created` / `checked`: Dean of Studies; the assigned lecturer only edits the text
* `published` (Freigabe), set or remove: only with the **release right**
* Any transition within those rights (e.g. `created` → `published`)
* Who has which right: [Roles & Permissions](00c-roles-and-permissions.md)
```

## What each status does

* Each status level is a PDF filter ([Export](17-export.md))

| Status | Means | All PDF | Checked PDF | Official PDF, public pages ⚑ |
|---|---|---|---|---|
| ○ `created` | not verified yet | ✓ | – | – |
| ◐ `checked` | verified, not public | ✓ | ✓ | – |
| ● `published` | verified and public | ✓ | ✓ | ✓ |

* All, Checked: watermark "Entwurf / Draft", status mark per module, every section shown
* Official: no watermark, no status marks; a section whose modules are all left out is dropped, sections without modules (text only, chapter headings, e.g. DaCS 4 and 4.1) always print; the PDF that is issued
* Copies keep the source's status: after Prepare a term, copied `published` descriptions are released in the new term at once; what needs review = the "Changed since creation" filter ([Descriptions List](15-descriptions-list.md) L3), not the status

```admonish old "Old system"
Draft PDF had all descriptions, `checked` changed nothing
```

## Flows

**R1. Set the status of one description**
* Where: edit page → status control (S4)
* Without the release right: `published` disabled ("Needs release right")

**R2. Set the status in bulk**
* Where: descriptions list → filter by status (e.g. chip "created 40") → select rows (or all) → **Set status ▾**
* Typical release: filter **checked** → select all → **published**
* Dialog S2: "Publish 37 descriptions?" → confirm

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Status chips**, **S2. Bulk status dialog**: in the [descriptions list mockup](../../mockups/modulhandbuch/descriptions-list.html)
* **S4. Status control** (description edit page): [mockup](../../mockups/modulhandbuch/description-edit.html)
   * `● published` clickable only with the release right
   * Disabled while there are unsaved changes ("Save first")

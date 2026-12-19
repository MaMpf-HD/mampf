# Flows & Screens: Review & Publish

* Publishing is a **status flag**, nothing more
* Two independent flags:

| Flag | On | Values | Means |
|---|---|---|---|
| Description status | `ModuleEdition.status` | `created` / `checked` / `published` | How far the text is; decides which PDF it is in ([below](#what-each-status-does)) |
| Handbook status | `Handbook.status` | `draft` / `published` | "This handbook is online." Public pages show only `published` handbooks. |

```admonish info "Release is a separate right"
* Description status: a manual flag; nothing changes it automatically, saving keeps it
* `created` / `checked`: Dean of Studies; the assigned lecturer only edits the text
* `published` (Freigabe), set or remove: only with the **release right**
* Any transition within those rights (e.g. `created` → `published`)
* Who has which right: [Roles & Permissions](00c-roles-and-permissions.md)
* Enforced workflow (fixed order, reset on edit): [Future Extensions](09-future-extensions.md#enforced-review-workflow)
```

## What each status does

* **Confirmed**: people care about `checked` and `published`; `created` is work in progress

| Status | Means | Draft PDF | Official PDF, public pages |
|---|---|---|---|
| ○ `created` | not verified yet | "not checked yet" line only | – |
| ◐ `checked` | verified, not public | ✓ | – |
| ● `published` | verified and public | ✓ | ✓ (published handbooks only) |

* Draft PDF = `checked` + `published` ([Export](17-export.md) E1); official PDF = `published` ([Export](17-export.md) E2)
* Old system: Draft PDF had all descriptions, `checked` changed nothing
* Mockups: export menu counts, Draft PDF preview with the "not checked yet" lines, status hint on the edit page, bulk dialog text

## Flows

### Description status (`ModuleEdition`)

**R1. Set the status of one description**
* Where: edit page → status control (S4)
* Without the release right: `published` disabled ("Needs release right")
* If the description is in a published handbook: the confirmation says so ("IAD appears in / disappears from the official PDF of BSc 100%")

**R2. Set the status in bulk**
* Where: descriptions list → filter by status (e.g. chip "created 40") → select rows (or all) → **Set status ▾**
* Typical release: filter **checked** → select all → **published**
* Dialog S2: "Publish 37 descriptions? 12 are used in published handbooks and appear there now." → confirm

**R3. Edit a published description**
* See [Description Editing](13-description-editing.md) D3: status kept, change live at once, the save names every handbook

### Handbook status (`Handbook`)

**R4. Publish a handbook**
* Where: handbook editor → **Publish** → dialog S3
* If `issue_date` empty: "Set the issue date first" (blocks)
* If descriptions are not `published`: "3 descriptions are not published and will be missing from the official PDF: IPK, IITS3, MLat." → **Publish anyway** / **Go to descriptions**
* Result: `published`, `published_at` set; visible on public pages

**R5. Unpublish a handbook**
* Editor → ⋯ → **Unpublish** → "Removes BSc 100% WS 2026/27 from public pages." → confirm → `draft`

**R6. Publish the whole term** (shortcut)
* Handbooks list → filter term → select → **Publish** → R4's checks per handbook; the result lists the blocked ones

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Status chips**, **S2. Bulk status dialog**: in the [descriptions list mockup](../../mockups/modulhandbuch/descriptions-list.html)
* **S3. Publish handbook dialog**: in the [editor mockup](../../mockups/modulhandbuch/handbook-editor.html)
* **S4. Status control** (description edit page): [mockup](../../mockups/modulhandbuch/description-edit.html)
   * `● published` clickable only with the release right
   * Disabled while there are unsaved changes ("Save first")

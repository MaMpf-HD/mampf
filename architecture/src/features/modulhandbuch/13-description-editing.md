# Flows & Screens: Description Editing

* Edit one `ModuleEdition` (one module in one term)

## Flows

**D1. Open a description**
* From the handbook editor: row click → side panel (S2) → **Open full page** if needed
* From the descriptions list: row click → edit page (S1)
* From a module's detail ([Base Data](11-base-data.md) S2): "Descriptions per term" → open

**D2. Save** (status `created`)
* Fields: `language`, `name`, `lv_number`, `ects`, text fields, `responsible_user_id`, `internal_remarks`
* Result: saved; status stays `created`

**D3. Save** (status `checked` / `published`)
* Result: saved; status stays as it is
* If `published`: dialog S3 first, naming every handbook where the change goes live → **Save** / Cancel
* If only internal fields changed (`internal_remarks`, `responsible_user_id`): no dialog
* Status itself: separate control ([Review & Publish](14-review-and-publish.md) S4)

**D4. Compare with previous term**
* Toggle **Compare with SoSe 2026** (the `cloned_from`) → word diff per field (added green, removed red); unchanged fields collapsed
* If the language changed since: no diff, previous text shown next to the current one
* If no `cloned_from` (new module): toggle hidden

**D5. Step through a list**
* Opened from a filtered list (e.g. "WS 2026/27 · created") → header **‹ 3 of 12 ›**; ‹ › keeps the filter
* If unsaved changes: "Save / Discard / Stay"

**D6. Preview and PDF**
* **Preview**: the module page as printed; labels in the language of the handbook it was opened from, else the edition's
* **PDF**: single module PDF ([Export](17-export.md) E3)

**D7. Change the language**
* Switch `language` de → en → hint "Translate name and text fields; the handbook prints them as entered."
* Nothing is translated automatically

**D8. See who changed it**
* "Last changed <date> · <name>" at the bottom ([History](18-history.md))

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Description edit page**: [mockup](../../mockups/modulhandbuch/description-edit.html)
   * Status buttons disabled while there are unsaved changes
   * Text fields grow with content; lists and simple tables allowed
* **S2. Side panel** (from the handbook editor): [mockup](../../mockups/modulhandbuch/handbook-editor.html)
   * Quick fixes without leaving the editor; same save rules as S1
* **S3. Save dialog** (published description): [mockup](../../mockups/modulhandbuch/description-edit.html)
   * To take it out of the official PDFs: set the status separately
* **S4. Compare view**: [mockup](../../mockups/modulhandbuch/description-edit.html)
* **Read-only view**: [mockup](../../mockups/modulhandbuch/description-edit.html)
   * For the assigned lecturer once the description is `published` ([Roles & Permissions](00c-roles-and-permissions.md))
   * S1 without Save; status as a pill only; internal fields read‑only

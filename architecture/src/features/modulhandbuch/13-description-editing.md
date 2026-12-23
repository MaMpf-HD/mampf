# Flows & Screens: Description Editing

* Edit one `ModuleEdition` (one module in one term)

## Flows

**D1. Open a description**
* From the handbook editor: row click → side panel (S2) → **Open full page** if needed
* From the descriptions list: row click → edit page (S1)
* From a module's detail ([Base Data](11-base-data.md) S2): "Descriptions per term" → open

**D2. Save**
* Fields: `name`, `teaching_language`, `lv_number`, `ects`, text fields, `responsible_user_id`, `internal_remarks`
   * `responsible_user_id`, `internal_remarks`: the Dean only ([Roles & Permissions](00c-roles-and-permissions.md))
* Result: saved
* Which handbooks the change reaches: the "Used in" panel on the page

```admonish decision "Save never touches the status"
* The status never changes on save; nothing else happens (no dialog)
* Status itself: separate control ([Review & Release](14-review-and-publish.md) S4)
```

```admonish decision "No previous / next"
Each description is opened from the list (or a handbook); the edit page has no ‹ › to step to the next one. The old edit form had none either
```

**D6. Preview and PDF**
* **Preview**: the module page as printed; labels in the language of the handbook it was opened from, else from `teaching_language` (`de` → German, `en` / `de_or_en` → English)
* **PDF**: single module PDF ([Export](17-export.md) E3)

**D7. Change the teaching language**
* Switch `teaching_language` (e.g. `de` → `en`) → hint "Only the printed Language changes; name and text fields are printed as entered."
* Nothing is translated automatically

**D8. See who changed it**
* "Last changed \<date> · \<name>" at the bottom ([History](18-history.md))

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Description edit page**: [mockup](../../mockups/modulhandbuch/description-edit.html)
   * Status buttons disabled while there are unsaved changes
   * Text fields grow with content; lists and simple tables allowed
* **S2. Side panel** (from the handbook editor): [mockup](../../mockups/modulhandbuch/handbook-editor.html)
   * Quick fixes without leaving the editor; same save rules as S1
* **Read-only view**: [mockup](../../mockups/modulhandbuch/description-edit.html)
   * For the assigned lecturer once the description is `published` ([Roles & Permissions](00c-roles-and-permissions.md))
   * S1 without Save; status as a pill only; internal fields read‑only (as always for the lecturer)

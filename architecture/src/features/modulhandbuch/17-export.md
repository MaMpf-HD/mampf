# Flows & Screens: Export

* PDFs of handbooks and single modules; public web pages: [Public Pages](19-public-pages.md)
* Who may run which export: [Roles & Permissions](00c-roles-and-permissions.md)

```admonish decision "Confirmed: the output is PDF"
* Old system: PDF buttons (Draft PDF, PDF, single module PDF)
* Deliverable: the **PDF**, made with LaTeX; staff can also download the `.tex` source and a Typst `.typ` source
* Old → new LaTeX design: [LaTeX](22-latex.md)
```

## Flows

* Three handbook PDFs, one per status level ([Review & Release](14-review-and-publish.md#what-each-status-does)); menu: **PDF ▾** with counts "All · 40", "Checked · 34 of 40", "Official · 25 of 40"

**E1. All / Checked PDF** (drafts)
* Where: handbook editor (or Handbooks list ⋯) → **PDF ▾ → All** or **Checked** → "Preparing PDF…" (S3) → download
* Content:
   * All: every description (`created` + `checked` + `published`)
   * Checked: `checked` + `published`
   * both: watermark "Entwurf / Draft", status mark per module, every section shown
* Old Draft PDF = All; Checked gives `checked` a meaning

**E2. Official PDF**
* Where: handbook editor (or Handbooks list ⋯) → **PDF ▾ → Official**
* Content: only `published` descriptions; no watermark, no status marks
   * a section whose modules are all left out is dropped (no heading without content)
   * sections without modules always print: text‑only sections and chapter headings (DaCS: 4 *Elective modules*, 4.1 table)
* The PDF that is issued; the Dean can always download it (whether it is public: [Public Pages](19-public-pages.md))

**E3. Single module PDF**
* Where: every place that shows a module (descriptions list row ⋯, edit page, editor row) → **PDF**
* Content: one module page as printed, no handbook around it; labels from `teaching_language` (`de` → German, `en` / `de_or_en` → English)
* Mockups: printable page via the browser (`exportModulePage` in `mock-data.js`)

**E4. Check all modules render**
* Where: handbook editor → **Check render**
* Each module rendered alone → result S2: "39 ok, 1 failed: IPK (unclosed table in Literature)" → **Open** jumps to the description
* When: before E1 / E2, especially after migration or big edits

**E5. Download `.tex` source**
* Where: handbook editor → **PDF ▾ → Source (.tex)**, filter All / Checked / Official; old Output → Latex
* Content: a zip with the `.tex` file and the template's class / style files; compiles on its own ([LaTeX](22-latex.md#engine-and-source-download))

**E6. Export failed**
* Never a half PDF: a message with the failing module(s), as in E4

**E7. Download Typst source**
* Where: handbook editor → **PDF ▾ → Source (.typ)**, filter All / Checked / Official
* Content: one `.typ` file, converted from the stored LaTeX (module fields, `Handbook#intro`, `Section` intro / outro, e.g. via Pandoc); staff compile / adjust it themselves
   * page layout: a fixed Typst template (`LatexLayout` has no Typst equivalent)
   * hand‑made title pages / own commands may not convert cleanly → the export lists what could not be converted, never fails silently
* LaTeX stays the engine for the PDFs; storage stays LaTeX ([LaTeX](22-latex.md#engine-and-source-download))

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Export menu**, **S2. Check render result**, **S3. Preparing**: in the [editor mockup](../../mockups/modulhandbuch/handbook-editor.html)
   * File names: `MHB_<short_name>_<term>[_all|_checked].pdf` (Official without suffix); sources `.tex` / `.typ` alike

## Rendering engine

```admonish decision "LaTeX, as in the old system"
* Stored texts: LaTeX fragments ([Handbooks](04-handbooks.md), [Module Editions](03-module-editions.md))
* One template per output (handbook, single module) puts them together
* Why: the old data is LaTeX; staff want the `.tex` source (E5); module texts carry a little math
* Rejected: Markdown storage (old texts would need converting; source download would not be LaTeX)
* Typst: only as an extra source download (E7), not as the engine
```

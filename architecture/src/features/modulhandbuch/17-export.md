# Flows & Screens: Export

* PDFs of handbooks and single modules; public web pages: [Public Pages](19-public-pages.md)
* Who may run which export: [Roles & Permissions](00c-roles-and-permissions.md)

```admonish info "Confirmed: the output is PDF"
* Old system: PDF buttons (Draft PDF, PDF, single module PDF)
* Deliverable: the **PDF**, made with LaTeX; staff can also download the `.tex` source
* Old → new LaTeX design: [LaTeX](22-latex.md)
```

## Flows

**E1. Draft PDF of a handbook**
* Where: handbook editor (or Handbooks list ⋯) → **Draft PDF** → "Preparing PDF…" (S3) → download
* Content: `checked` + `published` descriptions, each with a status mark; watermark "Entwurf / Draft"; empty sections shown
   * a `created` one: only a line "IAD · Introduction to …: not checked yet"; its text is in the single module PDF (E3)
   * changed against the old Draft PDF (all descriptions): gives `checked` a meaning ([Review & Publish](14-review-and-publish.md#what-each-status-does))
* Menu shows how many entries each PDF holds: "Draft PDF · 34 of 40", "Official PDF · 25 of 40"

**E2. Official PDF**
* Where: handbook editor → **Draft PDF ▾ → Official PDF**
* Content: only `published` descriptions; others and empty sections left out; no watermark
* Draft handbook: as a preview for those who may edit it; everyone else only for `published` handbooks

**E3. Single module PDF**
* Where: every place that shows a module (descriptions list row ⋯, edit page, editor row) → **PDF**
* Content: one module page as printed, no handbook around it; labels in the edition's language
* Mockups: printable page via the browser (`exportModulePage` in `mock-data.js`)

**E4. Check all modules render**
* Where: handbook editor → **Check render**
* Each module rendered alone → result S2: "39 ok, 1 failed: IPK (unclosed table in Literature)" → **Open** jumps to the description
* When: before E1 / E2, especially after migration or big edits

**E5. Download source**
* Where: handbook editor → **Draft PDF ▾ → Source** (draft or official filter); old Output → Latex
* Content: a zip with the `.tex` file and the template's class / style files; compiles on its own ([LaTeX](22-latex.md#engine-and-source-download))

**E6. Export failed**
* Never a half PDF: a message with the failing module(s), as in E4

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Export menu**, **S2. Check render result**, **S3. Preparing**: in the [editor mockup](../../mockups/modulhandbuch/handbook-editor.html)
   * File names: `MHB_<short_name>_<term>[_draft].pdf`

## Rendering engine

* **Decided: LaTeX**, as in the old system
   * stored texts: LaTeX fragments ([Handbooks](04-handbooks.md), [Module Editions](03-module-editions.md))
   * one template per output (handbook, single module) puts them together
* Why: the old data is LaTeX; staff want the `.tex` source (E5); module texts carry a little math
* Rejected: Typst, Markdown storage (old texts would need converting; source download would not be LaTeX)

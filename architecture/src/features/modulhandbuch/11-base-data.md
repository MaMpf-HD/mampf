# Flows & Screens: Base Data

* `HandbookSeries`, `CurriculumModule`, `LatexLayout`

## Flows

### CurriculumModule

**F1. Create a module**
* Where: Master data → Curriculum modules → **New module**
* Fields: `code`, `sort_key`, `title` (internal, never printed), `subject_area`, `info` (old Code form: Name, Kurz, Fachgebiet, Info)
* Result: listed as active, "not used yet"; no `ModuleEdition` yet (comes when added to a handbook)
* If `code` exists: error on the field, link to the existing module

**F1b. Create a module from the handbook editor** (the common case)
* Where: Add module → search "IARCA" → no result → **Create module "IARCA"**
* Result: same small form inline, code prefilled; on save the module is created and added ("Add empty")

**F2. Edit a module**
* Fields: `code`, `sort_key`, `title`, `subject_area`, `info`
* If used: banner "Used in 14 terms. Subject area changes everywhere; printed names are not affected."

* Change `code` of a used module: on save a warning "Used in 14 terms; public links and old handbooks show the new code" → **Change code** / Cancel
   * the new code must still be unique (F1 rule)

```admonish decision "Code stays editable, with a warning"
* Typos and renamed codes can be fixed without a new module
* Every term shows the new code, also old handbooks when exported again; ⚑ public links by code change too ([Public Pages](19-public-pages.md))
* A new *version* of a module still gets a new code ([Base Data](02-base-data.md) Behavior)
```

**F3. Deactivate / reactivate**
* Changes only `active`, nothing else
* **Deactivate**: "IAML will be hidden in Add module. Existing handbooks keep it."
   * cloning still copies it; "Check the new term" lists it ([Cloning](16-cloning.md) C8)
* **Reactivate**: reverses it (e.g. IAI came back in WS 2025/26)

**F4. Delete**
* Only without any `ModuleEdition` (typo, created by mistake)
* Otherwise disabled: "Has descriptions in 5 terms. Deactivate instead."

### HandbookSeries

**P1. Create a program** (new PO (Prüfungsordnung) / new program)
* Where: Master data → Study programs → **New program**
* Fields: `name`, `short_name`, `default_language`, `info`; `expires_on` empty
* Result: offered in New handbook / Prepare a term

**P2. Edit**
* `name`, `info`, `default_language`: existing handbooks keep their `language`; only new ones use the new default
* `short_name`: warns, public URLs change

**P3. Expire** (PO runs out)
* Set `expires_on`, e.g. 2026‑01‑01 for "Informatik BSc 100% alt"
* After that date: not offered in New handbook / Prepare a term, so it is simply not cloned; old handbooks stay readable
* Clearing `expires_on` reactivates it

**How to handle a new PO** (a recipe, not a flow)
* Create the new program (P1)
* Optionally rename the old one and set its expiry (P2, P3), named as staff like
* Its first handbook: New handbook → new program + term → **Start empty** ([Handbook Building](12-handbook-building.md) H1), then add sections and modules
   * the module descriptions of that term already exist and are linked, not retyped (H8)

```admonish decision "No cloning from another program"
Cloning stays within one series ([Cloning](16-cloning.md)); a new PO's first handbook starts empty
```

**P5. Delete**
* Only without any `Handbook`; otherwise "Has 12 handbooks. Set an expire date instead."

### LatexLayout

* A reusable LaTeX style (everything before `\begin{document}`), picked per handbook ([LaTeX](22-latex.md#modulehandbooklatexlayout))
* Picking one for a handbook (LL3, LL4): [Handbook Building](12-handbook-building.md)

**LL1. Manage layouts**
* Where: Master data → **LaTeX layouts**
* **New layout**: empty, or **Duplicate** an existing one (the normal way to try something)
* Edit name, notes, source → see the result via Check render / a PDF of a handbook using it
* **Set as default**: preselected for new handbooks; turns the previous default off
* **Delete**: only when no handbook uses it

**LL2. Edit a layout in use**
* Warning: "Used by 12 handbooks. The change applies at their next export."
* To try without risk: Duplicate, switch one handbook to the copy

### Term

* Not managed here: MaMpf's term management; if the target term is missing, "Prepare a term" says: ask a MaMpf admin to create it

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Curriculum modules**: [mockup](../../mockups/modulhandbuch/master-data-modules.html)
   * Columns: code, `title` (else the name of the newest description), subject area, info, used in (first – last term), status
      * `info` as in the old Code list (Kurz, Name, Fachgebiet, Info, `tst_change`); shortened, full text on hover
   * Filters: search, subject area, active only (on by default)
   * Row click → S2; empty search → "No module 'XYZ'. [+ Create module XYZ]"
* **S2. Curriculum module detail**: [mockup](../../mockups/modulhandbuch/curriculum-module-detail.html)
   * "Descriptions per term": each edition with name, teaching language, status, handbooks (old: Course list over all semesters)
   * Create: same form, empty, `code` editable; page or modal from S1 / handbook editor
* **S3. Study programs**: [mockup](../../mockups/modulhandbuch/master-data-programs.html)
   * Columns: name with its PO (from `name` / `info`), short name, language, expires, handbooks (count + latest term)
   * Expired: badge; two series of one program active in the same term are visible side by side
   * Filter: hide expired (on by default); row click → S4
* **S4. Study program detail**: [mockup](../../mockups/modulhandbuch/study-program-detail.html)
* **S5. LaTeX layouts**: [mockup](../../mockups/modulhandbuch/master-data-layouts.html); row click → S6
* **S6. LaTeX layout edit**: [mockup](../../mockups/modulhandbuch/master-data-layouts.html)

# Flows & Screens: Base Data

* `HandbookSeries`, `CurriculumModule`, `LatexLayout`

## Flows

### CurriculumModule

**F1. Create a module**
* Where: Master data → Curriculum modules → **New module**
* Fields: `code`, `sort_key`, `subject_area`, `info` (old Code form: Name, Kurz, Fachgebiet, Info)
* Result: listed as active, "not used yet"; no `ModuleEdition` yet (comes when added to a handbook)
* If `code` exists: error on the field, link to the existing module

**F1b. Create a module from the handbook editor** (the common case)
* Where: Add module → search "IARCA" → no result → **Create module "IARCA"**
* Result: same small form inline, code prefilled; on save the module is created and added ("Add empty")

**F2. Edit a module**
* Fields: `sort_key`, `subject_area`, `info`
* If used: banner "Used in 14 terms. Subject area changes everywhere; printed names are not affected."
* `code`: locked once a `ModuleEdition` exists (public URLs, old handbooks); a rename = new module (F5)

**F3. Deactivate / reactivate**
* **Deactivate**: "IAML will be hidden in Add module. Existing handbooks keep it."
   * cloning still copies it; clean up with "Check the new term" ([Cloning](16-cloning.md) C8)
   * add a note, e.g. "ab SoSe 2026 nicht mehr im MHB"
* **Reactivate**: reverses it (e.g. IAI came back in WS 2025/26)

**F4. Delete**
* Only without any `ModuleEdition` (typo, created by mistake)
* Otherwise disabled: "Has descriptions in 5 terms. Deactivate instead."

**F5. Rename** (old practice: new code)
1. Create the new module (F1), e.g. IOPSC
2. Deactivate the old one (F3), e.g. IOPWR, note "umbenannt in IOPSC"
3. In the next term's handbooks, swap the entry; "Copy from earlier term" can take IOPWR's text

### HandbookSeries

**P1. Create a program** (new PO / new program)
* Where: Master data → Study programs → **New program**
* Fields: `name`, `short_name`, `default_language`, `info`; `expires_on` empty
* Result: offered in New handbook / Prepare a term

**P2. Edit**
* `name`, `info`, `default_language`: existing handbooks keep their `language`; only new ones use the new default
* `short_name`: warns, public URLs change

**P3. Expire** (PO runs out)
* Set `expires_on`, e.g. 2026‑01‑01 for "Informatik BSc 100% alt"
* After that date: not offered in New handbook / Prepare a term; old handbooks stay readable and public
* Clearing `expires_on` reactivates it

**P4. New PO replaces old PO** (typical case)
1. Rename the old program to "… alt", set `expires_on` (P2, P3)
2. Create the new program with the plain name (P1)
3. New handbook for it → **Clone from** the old program's last handbook

**P5. Delete**
* Only without any `Handbook`; otherwise "Has 12 handbooks. Set an expire date instead."

### LatexLayout

* A reusable LaTeX style (everything before `\begin{document}`), picked per handbook ([LaTeX](22-latex.md#handbooklatexlayout))
* Picking one for a handbook (L2, L3): [Handbook Building](12-handbook-building.md)

**L1. Manage layouts**
* Where: Master data → **LaTeX layouts**
* **New layout**: empty, or **Duplicate** an existing one (the normal way to try something)
* Edit name, notes, source → see the result via Check render / Draft PDF of a handbook using it
* **Set as default**: preselected for new handbooks; turns the previous default off
* **Delete**: only when no handbook uses it

**L4. Edit a layout in use**
* Warning: "Used by 12 handbooks, 4 of them published. The change applies at their next export."
* To try without risk: Duplicate, switch one handbook to the copy

### Term

* Not managed here: MaMpf's term management; "Prepare a term" links there if the target term is missing

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Curriculum modules**: [mockup](../../mockups/modulhandbuch/master-data-modules.html)
   * Columns: code, name of the newest description (not stored), subject area, used in (first – last term), status
   * Filters: search, subject area, active only (on by default)
   * Row click → S2; empty search → "No module 'XYZ'. [+ Create module XYZ]"
* **S2. Curriculum module detail**: [mockup](../../mockups/modulhandbuch/curriculum-module-detail.html)
   * "Descriptions per term": each edition with name, language, status, handbooks (old: Course list over all semesters)
   * Create: same form, empty, `code` editable; page or modal from S1 / handbook editor
* **S3. Study programs**: [mockup](../../mockups/modulhandbuch/master-data-programs.html)
   * Columns: name, short name, language, expires, handbooks (count + latest term)
   * Filter: hide expired (on by default); row click → S4
* **S4. Study program detail**: [mockup](../../mockups/modulhandbuch/study-program-detail.html)
* **S5. LaTeX layouts**: [mockup](../../mockups/modulhandbuch/master-data-layouts.html); row click → S6
* **S6. LaTeX layout edit**: [mockup](../../mockups/modulhandbuch/master-data-layouts.html)

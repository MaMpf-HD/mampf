# Flows & Screens: Descriptions List

* Find, filter and export `ModuleEdition`s; bulk status; clean up
* Who may do what: [Roles & Permissions](00c-roles-and-permissions.md)

## Flows

**L1. Find a description**
* Search "IAD" or "Algorithmen"
* Default: newest term with handbooks; **all terms** is one click (old Course list)

**L2. Filter**
* Combine: term, program / handbook, subject area, language, status, source, in handbooks, search
* Status chips show counts for the current filters; **Reset filters** link

**L3. See what changed since cloning** (old Quelle filter)
* Filter **Source**: *new* (no `cloned_from`) · *copied unchanged* (no printed field edited since) · *edited since copy*
* Typical: after Prepare a term, "WS 2026/27 · edited since copy" = what needs review

**L4. Choose columns** (old Extra Feld 1–4)
* **Columns ▾** → tick extra fields (lecturers, ECTS, LV‑Nr., cycle, responsible, last changed …)
* Filters and columns live in the URL: a shared link shows the same list; ‹ › on the edit page uses it

**L5. Export CSV**
* **CSV** → current filter and columns, all rows (not only the page)

**L6. Bulk status**
* Select rows → **Set status ▾** ([Review & Publish](14-review-and-publish.md) R2)

**L7. Clean up**
* Filter **In handbooks: none** → descriptions no handbook lists anymore (e.g. ILat WS 2026/27)
* Row ⋯ → **Delete**, or select → **Delete** (bulk); asks once
* Rows in a handbook: no Delete

**L8. Open and step**
* Row click → edit page with ‹ n of N › over the current list

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Descriptions list**: [mockup](../../mockups/modulhandbuch/descriptions-list.html)
   * Row ⋯: Open, PDF, Delete (only "used in 0")
   * "Used in" click → popover with the handbook names
* **S2. Columns popover**, **S3. Delete dialog**: in the same mockup
* **Lecturer view**: same mockup, logged in as the assigned lecturer
   * "My descriptions": own rows only ([Roles & Permissions](00c-roles-and-permissions.md))
   * No checkboxes, bulk bar or Delete; Columns and CSV available

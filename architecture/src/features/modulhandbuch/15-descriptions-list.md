# Flows & Screens: Descriptions List

* Find, filter and export `ModuleEdition`s; bulk status; clean up
* Who may do what: [Roles & Permissions](00c-roles-and-permissions.md)

## Flows

**L1. Find a description**
* Search "IAD" or "Algorithmen"
* Default: newest term with handbooks; **all terms** is one click (old Course list)

**L2. Filter**
* Combine: term, program / handbook, subject area, teaching language, status, source, changed since creation, in handbooks, search
* Status chips show counts for the current filters; **Reset filters** link

**L3. See what changed since cloning** (old Quelle filter, split in two)
* Filter **Source** (stored `source`, set once at creation, [Module Editions](03-module-editions.md)):
   * *new* (created by the Dean, empty) · *copied* (cloning or "Copy from earlier term")
   * imported descriptions: their old Quelle as it was (01 Admin … 05 Test)
* Filter **Changed since creation**: *yes* · *no*; from `updated_at` > `created_at` (column may show `updated_by_id`, e.g. the lecturer)
   * ⚑ a status‑only change also counts as "changed"; if not wanted, compare only printed fields (needs a stored "last content change" time)
* Typical: after Prepare a term, "WS 2026/27 · copied · changed: yes" = what needs review

**L4. Choose columns** (old Extra Feld 1–4)
* **Columns ▾** → tick extra fields (lecturers, ECTS, LV‑Nr., cycle, responsible, last changed …)
* Filters and columns live in the URL: a shared link shows the same list; ‹ › on the edit page uses it

**L5. Export CSV**
* **CSV** → current filter and columns, all rows (not only the page); Dean and assigned lecturer (own rows)

**L6. Bulk status**
* Select rows → **Set status ▾** ([Review & Release](14-review-and-publish.md) R2)

**L7. Clean up**
* Filter **In handbooks: none** → descriptions no handbook lists anymore (e.g. ILat WS 2026/27)
* Row ⋯ → **Delete**; asks first
* Rows in a handbook: no Delete

```admonish decision "One at a time"
No bulk delete: the bulk bar only sets the status ([Requirements](00a-requirements.md#module-descriptions) R-DE-14)
```

**L8. Open and step**
* Row click → edit page with ‹ n of N › over the current list

**L9. New description**
* Where: list → **New description** → module + term → **Empty** / **Copy from \<earlier term>**
   * Copy keeps the source's status; Empty starts `created`
* Result: the edit page opens; in no handbook until added ([Handbook Building](12-handbook-building.md) H8)

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Descriptions list**: [mockup](../../mockups/modulhandbuch/descriptions-list.html)
   * Row ⋯: Open, PDF, Delete (only "used in 0")
   * "Used in" click → popover with the handbook names
* **S2. Columns popover**, **S3. Delete dialog**: in the same mockup
* **Lecturer view**: same mockup, logged in as the assigned lecturer
   * "My descriptions": own rows only ([Roles & Permissions](00c-roles-and-permissions.md))
   * No checkboxes, bulk bar or Delete; Columns and CSV available

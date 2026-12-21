# Flows & Screens: Cloning

* Copy handbooks into another term, always within the same series (program + PO); never across programs
* Who may do it: [Roles & Permissions](00c-roles-and-permissions.md)

```admonish note "Decided: a clone copies everything as it is; only the term changes"
* Copied unchanged: sections, entries, descriptions, **incl. inactive modules** and `internal_remarks`
* Description `status`: **kept**; `cloned_from`: set
* `issue_date`: kept; the Dean updates it by hand
* Clean-up (inactive modules, code swaps like ILat → MLat): done by staff afterwards, helped by a read‑only list (C8), never part of the copy
```

## Flows

**C1. Prepare a term** (normal case: everything)
* Where: Handbooks list → **Prepare a term…** (S1)
* Pick: target term (e.g. WS 2026/27); source preselected = latest term with handbooks (SoSe 2026)
* Summary: "Clone 12 programs from SoSe 2026 → WS 2026/27"; program list collapsed, all active programs ticked
* **Prepare** → progress per program → result S3: created / reused / failed per program
   * one failed program does not stop the others; **Retry** per program
* Then optional: **Check the new term** (C8)

**C2. Prepare a term, some programs only**
* As C1 → **Show programs** (S2) → untick some
* Programs with a handbook in the target term: greyed, "exists" (link), not tickable
* Source term selectable → bridges a skipped term (e.g. WS 2025/26 → WS 2026/27)

**C3. Clone one handbook into another term**
* Two entry points:
   * Handbooks list → row ⋯ → **Clone to another term** (S4) → target term → **Clone**
   * New handbook → program + term → **Clone from** → an earlier handbook of the same program
* Result: opens the new handbook

**C5. Target term missing**
* The picker shows only existing MaMpf terms; hint "Term not listed? Ask a MaMpf admin to create it."

**C6. Duplicate is blocked**
* At most one handbook per (series, term); cloning into a taken pair is **blocked as an action**, not silently skipped
   * Prepare a term: taken programs greyed (C2); all taken → **Prepare** disabled: "All programs already have a handbook in WS 2026/27."
   * C3: a taken target term is disabled in the picker, "exists" with a link
* Last guard: unique index on (`handbook_series_id`, `term_id`); a parallel request fails with "exists"

**C7. After cloning**
* Intro: copied; update the date on its title page and `issue_date` by hand
* Update what changed this term (add / remove modules, edit descriptions)

**C8. Check the new term** (read‑only list)
* Where: Handbooks list → **Check WS 2026/27** (also on the clone result)
* Lists per new handbook: entries whose module is **inactive** (e.g. ILat, IAML), entries with an empty description
* Each row links to the entry in the handbook editor; the Dean fixes it with the normal flows ([Handbook Building](12-handbook-building.md) H8 Add, H9 Move, H10 Remove)
   * code changes like ILat → MLat: done by staff
* Changes nothing; can run any time

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Prepare a term**, **S2. Programs expanded**, **S3. Result**, **S4. Clone one handbook**: in the [handbooks list mockup](../../mockups/modulhandbuch/handbooks-list.html)

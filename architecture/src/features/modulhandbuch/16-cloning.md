# Flows & Screens: Cloning

* Copy handbooks into another term
* Who may do it: [Roles & Permissions](00c-roles-and-permissions.md)

```admonish note "Decided: a clone copies everything as it is; only the term changes"
* Copied unchanged: sections, entries, descriptions, **incl. inactive modules** and `internal_remarks`
* Description `status`: **kept**; `cloned_from`: set
* New handbook: `draft`, `issue_date` cleared
* Clean-up (inactive modules, code swaps like ILat → MLat): a separate support function afterwards (C8), never part of the copy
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

**C3. Clone one handbook**
* Handbooks list → row ⋯ → **Clone to another term** (S4) → target term → **Clone** → opens the new handbook

**C4. New handbook by cloning**
* New handbook → program + term → **Clone from** → any earlier handbook of that program, or of another program for a new PO ([Base Data](11-base-data.md) P4)

**C5. Target term missing**
* The picker shows only existing MaMpf terms; hint "Term not listed? Create it in term management." (link)

**C6. Duplicate is blocked**
* At most one handbook per (program, term); cloning into a taken pair is **blocked as an action**, not silently skipped
   * Prepare a term: taken programs greyed (C2); all taken → **Prepare** disabled: "All programs already have a handbook in WS 2026/27."
   * C3 / C4: a taken target term is disabled in the picker, "exists" with a link
* Last guard: unique index on (`handbook_series_id`, `term_id`); a parallel request fails with "exists"

**C7. After cloning**
* Intro: copied; update the date on its title page (`issue_date` is set when publishing)
* Update what changed this term (add / remove modules, edit descriptions)

**C8. Check the new term** (support function)
* Where: Handbooks list → **Check WS 2026/27** (also on the clone result)
* Lists per new handbook: entries whose module is **inactive** (e.g. ILat, IAML), entries with an empty description
* Per row: **Remove from handbook** or **Swap for…** another module
   * swap ILat → MLat: removes the ILat entry, adds MLat at the same position, find‑or‑create its description
* Nothing changes without a click; read‑only, can run any time

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Prepare a term**, **S2. Programs expanded**, **S3. Result**, **S4. Clone one handbook**: in the [handbooks list mockup](../../mockups/modulhandbuch/handbooks-list.html)

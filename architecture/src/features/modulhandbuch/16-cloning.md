# Flows & Screens: Cloning

Copy handbooks into another term. Who may do it: see [Roles & Permissions](00c-roles-and-permissions.md).

```admonish note "Decided: a clone copies everything as it is; only the term changes"
Sections, entries and descriptions are copied unchanged, **including inactive modules** and `internal_remarks`; description `status` is **kept**; `cloned_from` is set. Only the new handbook starts as `draft` with `issue_date` cleared. Clean-up (inactive modules, code swaps like ILat → MLat) is a separate support function run afterwards (C8), never part of the copy.
```

---

## Flows

**C1. Prepare a term** (normal case: everything)
1. Handbooks list → **Prepare a term…**
2. Pick target term (e.g., WS 2026/27). Source preselected: latest term with handbooks (SoSe 2026).
3. Summary: "Clone 12 programs from SoSe 2026 → WS 2026/27". Program list collapsed, all active programs ticked.
4. **Prepare** → progress per program.
5. Result (S3): created / reused / failed per program.
6. Optional: **Check the new term** (C8).

**C2. Prepare a term, some programs only**
- Same as C1; step 3 → **Show programs** → untick some.
- Programs that already have a handbook in the target term are listed greyed and cannot be ticked: "exists" (link to it).

**C3. Clone one handbook**
1. Handbooks list → row ⋯ → **Clone to another term**.
2. Pick target term → **Clone** → result for that program → opens the new handbook.

**C4. New handbook by cloning**
- New handbook → program + term → **Clone from** → pick the source (any earlier handbook of that program, or of another program for a new PO, see [Base Data](11-base-data.md) P4).

**C5. Target term missing**
- Term picker shows only existing MaMpf terms. Hint: "Term not listed? Create it in term management." (link)

**C6. Duplicate is blocked**
- A handbook exists at most once per (program, term). Cloning into a pair that already has one is **blocked as an action**, not silently skipped:
  - Prepare a term: programs with a handbook in the target term are greyed, "exists" (C2); if all have one, **Prepare** is disabled: "All programs already have a handbook in WS 2026/27."
  - Clone one handbook (C3) / New handbook (C4): a target term that already has a handbook for this program is disabled in the picker, "exists" with a link.
- The unique index on (`study_program_id`, `term_id`) is the last guard: a second request at the same time fails with "exists".

**C7. After cloning**
1. Intro of each new handbook: copied from the source; update the date on its title page. `issue_date` (management) is set when publishing.
2. Update what changed per term (add / remove modules, edit descriptions).
3. Optional: **Check the new term** (C8).

**C8. Check the new term** (support function, after cloning)
1. Handbooks list → **Check WS 2026/27** (also offered on the clone result).
2. Lists per new handbook what may need attention: entries whose curriculum module is **inactive** (e.g. ILat, IAML), entries whose description is empty.
3. Per row: **Remove from handbook** or **Swap for…** another module (ILat → MLat: removes the ILat entry, adds MLat at the same position, find‑or‑create its description). One click each; nothing changes without a click.
- Read‑only check, can be run any time.

---

## Screens

### S1. Prepare a term (default)

```
Prepare a term

Target term   [WS 2026/27 ▾]
Source term   [SoSe 2026 ▾]   (latest term with handbooks)

Clone 12 programs from SoSe 2026 → WS 2026/27.
Module descriptions that already exist in WS 2026/27 are reused, others copied.
▸ Show programs (12 selected)
                                            [Cancel] [Prepare]
```

### S2. Prepare a term (programs expanded)

```
▾ Programs (11 of 12 selected)                         [Select all] [None]
  [✓] Informatik BSc 100%                    SoSe 2026 · 39 modules
  [✓] Informatik BSc 50%                     SoSe 2026 · 21 modules
  [ ] Informatik MSc DaCS                    SoSe 2026 · 47 modules
  [—] Mathematik BSc 100%                    exists in WS 2026/27
  Not offered: Informatik BSc 100% alt (expired 2026-01-01)
```

### S3. Result

```
Prepared WS 2026/27
Program                   Result
Informatik BSc 100%       39 created
Informatik BSc 50%         4 created · 17 reused
Informatik MSc DaCS       46 created · 2 reused   (1 inactive: IAML)
SciComp MSc               ✕ failed: <reason>                       [Retry]

[Go to handbooks WS 2026/27]   [Check WS 2026/27]
```

### S4. Clone one handbook

```
Clone Informatik BSc 100% · SoSe 2026
Target term [WS 2026/27 ▾]
⚠ A handbook for WS 2026/27 exists already.        (shown instead of the button)
                                            [Cancel] [Clone]
```

---

## Small Decisions

1. Default = everything, programs collapsed (staff: "select semester, all cloned").
2. Source term selectable, so a skipped term can be bridged (e.g., clone WS 2025/26 → WS 2026/27).
3. One failed program does not stop the others; **Retry** per program.

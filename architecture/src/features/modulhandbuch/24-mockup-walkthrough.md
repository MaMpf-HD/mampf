# Mockup Walkthrough

* One click‑through of every flow, in term order ([End-to-End Workflow](10-end-to-end-workflow.md)), to check that the mockups cover the flow docs
* Start: [All screens](../../mockups/modulhandbuch/index.html)
   * header **Log in as**: switch user (default: Dana Dekanat, Dean of Studies)
   * header **Screens ▾ → Reset mock data**: undo your clicks
* Flow IDs in brackets; gaps: [at the end](#gaps)

## 1. Base data

1. **Curriculum modules → New module**, code `IARCA` → "exists" with a link (F1)
2. Open **IAD** → title, sort key, subject area, info; banner "Used in …"; change the code → "Change code IAD → …?" warning (F2)
   * **Deactivate** / **Reactivate** (F3); **Delete** disabled: has descriptions (F4)
3. **Study programs → New program**: hint "one series = program + PO" (P1, new PO recipe)
   * filter **Expired only** → "Informatik BSc (alt PO 3.7.2012)", "Informatik BSc 100% alt"
   * open **Informatik BSc 100%** → PO, short name warning, **Expires on** (P2, P3); Delete disabled: has handbooks (P5)
4. **LaTeX layouts** → open **Standard** → Duplicate, Set as default, Delete, "Used by …" warning (LL1, LL2)

## 2. Prepare the next term

5. **Handbooks → Prepare a term…** → target SoSe 2027, source WS 2026/27 → **Show programs** → untick one → **Prepare** (C1, C2)
   * target WS 2026/27 instead: taken programs greyed "exists" (C6); hint "Term not listed? Ask a MaMpf admin" (C5)
6. Result → **Check the new term** (also a button on the list): inactive modules, empty descriptions, links into the editor (C8)
7. Row ⋯ → **Clone to another term** (C3); **New handbook** → program + term → **Start empty** (title, template intro, first section "Pflichtmodule") / **Clone from** (H1, H2); a taken pair shows a warning

## 3. Build a handbook

8. Open **Informatik BSc 100% · WS 2026/27** → header: title, issue date, language, **Layout** + edit link (LL3)
9. **Intro** block ✎ → LaTeX source (H4)
10. **+ Section** → title with suggestions; **Insert section below**, drag, edit, **Delete section** (H5, H6, H7)
11. **Add module** (H8, F1b):
    * `IACO` → exists in WS 2026/27 → **Add**
    * `MLC1` → missing, has an earlier one → **Copy from …** / **Empty**
    * `IPK` → never had one → **Add empty**
    * `IAD` → already in this handbook (disabled)
    * `XYZ` → **Create module "XYZ"**
    * `MD1` (inactive) → "exists but is inactive", no Create; **Show inactive** → listed, disabled
12. Drag an entry, row ⋯ → **Move to…**, **Remove from handbook** (H9, H10); row click → side panel, change teaching language, Save (H11)
13. **Check render** (1 failed); **PDF ▾** All / Checked / Official with counts, Source (.tex) / (.typ); ⋯ → **Delete handbook** (H12, E1, E2, E4, E5, E7, H3)

## 4. Descriptions

14. **Descriptions** → search, term (all terms), program, subject area, teaching language, Source (new / copied / old Quelle), Changed, In no handbook; status chips; **Columns**; **CSV** (L1–L5)
15. Tick rows → **Set status ▾** (L6, R2); filter **In no handbook** → row ⋯ **Delete** (L7)
16. **New description** → MLC1 + WS 2026/27 → Copy / Empty (L9)
17. Open **MA4 · WS 2026/27** (D1, L8):
    * edit, change **Teaching language** → hint; **Save**, no dialog (D2, D7)
    * **Preview** tab, **PDF** (D6, E3)
    * Details: Source, Changed since creation, created / changed (D8); status buttons (R1)
18. **Log in as** Prof. Dr. Anna Algo → "My descriptions", own rows only; published ones read‑only; internal fields read‑only; no status, no Delete ([Roles](00c-roles-and-permissions.md))
19. **Log in as** Not logged in → staff screens say "Log in to open this page."

## 5. Public pages ⚑

20. Editor ⋯ → **Public link**: page, embed, JSON (Pu3, Pu4, Pu7)
21. **Public handbook page** → term selector, Official PDF, **Show draft** as Dean (Pu1, Pu2, Pu5); **Public module page**

## 6. Migration

22. **Import report** → run selector, reasons as chips, Open / Resolved / Repeat after final ([Migration](23-migration.md))

## Coverage

| Doc | Flows | Mockup |
|---|---|---|
| [Base Data](11-base-data.md) | F1, F1b, F2, F3, F4, P1, P2, P3, P5, LL1, LL2, new PO recipe | ✓ |
| [Cloning](16-cloning.md) | C1, C2, C3, C5, C6, C8 | ✓ |
| [Handbook Building](12-handbook-building.md) | H1–H12, LL3, LL4 | ✓ |
| [Description Editing](13-description-editing.md) | D1, D2, D6, D7, D8 | ✓ |
| [Descriptions List](15-descriptions-list.md) | L1–L9 | ✓ |
| [Review & Release](14-review-and-publish.md) | R1, R2 | ✓ |
| [Export](17-export.md) | E1–E7 | ✓ |
| [Public Pages](19-public-pages.md) ⚑ | Pu1–Pu5, Pu7 | ✓ |

Not shown on purpose (mockup only; the doc is enough):
* C1 failure + **Retry**, E6 failed export: error states
* R1 "Needs release right": every Dean has the right; a lecturer gets `set_status` denied
* C7 (manual steps), Pu6 (server redirect): no screen

## Gaps

* None: every flow in the docs is shown in a mockup or listed above as not shown on purpose

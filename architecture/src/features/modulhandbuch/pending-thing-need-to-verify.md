# To Verify

Open points to recheck with the staff or in the old system. Each item links to where it comes from; when an item is answered, update that doc and tick it here.

## 0. Old system: checks and data access

- [ ] **Ask the admin of the old Portfolio system** (in the screenshots Thomas Kloepfer creates semesters and LSF records) for a **read‑only database dump**, or at least the table structure. The migration needs it anyway; with it, the source‑03 count (§1), the status field (§2), the Headers of all handbooks ([LaTeX Migration](23-latex-migration.md)) and Modul records with source "05 Test" are one query each.
- [ ] **You: Output → Latex for one handbook** (e.g. Informatik BSc 100%, SoSe 2026), saved into the project. It shows (1) whether the old generator writes the Gruppierung headings itself or they are in the Latex Intro (if the generator writes them and our template also writes `\chapter{title}`, the heading is printed twice), (2) the LaTeX of a module page, which our template must reproduce, (3) the assembly order, as reconstructed in [Old System: LaTeX Structure](00d-old-latex-structure.md#how-the-pdf-is-built).
- [ ] **You: StudDekanin → ModulListe → `Ansicht` and `Extra Feld 1–4`**: is there a status / Freigabe column? (§2) Otherwise it is only in the database.

## 1. Roles

Decided: one role `dean_of_studies` (faculty‑wide) plus the per‑description assignment `responsible_user_id` for lecturers (not a role) → [Roles & Permissions](00c-roles-and-permissions.md). Remaining assumptions are marked ⚑ there. To check:

- [ ] **Check (old data):** how many Module have Course Source "03 erstellt durch Dozent", per semester (recent terms)? StudDekanin → ModulListe → filter **Quelle**, or the database dump (§0). Decided for v1: only the Dean creates descriptions, lecturers only edit their own. If the count is noticeable, ask the staff: "Lecturers sometimes created module descriptions themselves in the Dozent tab. Now the Studiendekanat creates them and assigns the lecturer, who fills them in. Is that OK?" → [Roles & Permissions](00c-roles-and-permissions.md#changes-against-the-old-system)

## 2. Status & release

- [ ] Where is the status (`created` / `checked` / `published`, Freigabe) stored in the old system? No button or field is visible in the PDFs, not even in the Modul edit form, but it exists (Output_Html `draft=1` shows "nicht freigegebene" modules). Needed to migrate the status. See §0 (Ansicht / Extra Feld, database dump).
- [ ] **Ask the staff: does `checked` affect the two status exports?** Old system and new: **Draft PDF** (all descriptions) and **PDF / Official PDF** (released = `published` only). Should one of them depend on `checked` (e.g. a draft with only `checked` + `published`)? Until answered, `checked` is a progress marker only. → [Review & Publish](14-review-and-publish.md), [Module Editions](03-module-editions.md#status-lifecycle), [Export](17-export.md)

## 3. Base data & lookups

- [ ] **Tell the staff** (no question): Fachgebiet is now a fixed list in code (`subject_area` enum); a new value needs a developer. → [Base Data](02-base-data.md#not-migrated)
- [ ] LSF‑Sortierung and LSF fields: still needed? (LSF replaced by heiCO since SoSe 2024.) Do not implement until answered. In the old data 12 of 21 LSF categories are unused, which supports dropping it. → [Domain Model](01-domain-model.md#old-system--new), [Module Editions](03-module-editions.md)

## 7. Export & public pages

- [ ] **Old links:** which external websites use Output_Html (html / JSON), and which scripts / parameters do they call? They must keep working or be switched to the new public pages. Links use database ids (`id_modulhandbuch=13`), so we need an old‑id → new‑page mapping or redirects. Module links use `?code=…` (plus `semester`, `l`, `draft`): check whether `?code=MB1` or `?code=MB01` works on the old system, to map them to `code` or `sort_key`. → [Old system: all screens](20-old-handbook-system-all-screens.md)

## 9. Mockups not yet on mock data

Already on [mock data](../../mock_data/modulhandbuch/README.md): master data (modules, programs, program detail), descriptions list, description edit, handbooks list, handbook editor. The rest still use their own inline data:

- [ ] **[Import report](../../mockups/modulhandbuch/import-report.html):** waits for the migration decisions (see §3 and §4: code clean‑up, placeholder codes, lecturer matching).
- [ ] **[Index](../../mockups/modulhandbuch/index.html):** works as the start page; recheck its texts and links once the other pages are final.
- [ ] **[Public handbook](../../mockups/modulhandbuch/public-handbook.html)** (and [Public module](../../mockups/modulhandbuch/public-module.html)): unclear what the public pages should look like; no existing site to compare with yet. Depends on the old‑links question in §7.

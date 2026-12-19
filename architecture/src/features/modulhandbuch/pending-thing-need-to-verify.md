# To Verify

* Open points to recheck with the staff or in the old system
* Each item links to where it comes from
* When answered: update that doc, tick the item here

## 0. Old system: checks and data access

- [ ] **Ask the admin of the old Portfolio system** for a **read‑only database dump**, or at least the table structure
   * who: in the screenshots Thomas Kloepfer creates semesters and LSF records
   * why: the migration needs it anyway; with it these are one query each:
      * the source‑03 count (§1)
      * the status field (§2)
      * the Headers of all handbooks ([Migration → LaTeX](23-migration.md#latex))
      * Modul records with source "05 Test"
- [ ] **You: Output → Latex for one handbook** (e.g. Informatik BSc 100%, SoSe 2026), saved into the project
   * shows (1): does the old generator write the Gruppierung headings itself, or are they in the Latex Intro?
      * if the generator writes them and our template also writes `\chapter{title}`, the heading is printed twice
   * shows (2): the LaTeX of a module page, which our template must reproduce
   * shows (3): the assembly order, as reconstructed in [Old Handbook System](00b-old-handbook-overview.md#how-the-pdf-is-built)
- [ ] **You: StudDekanin → ModulListe → `Ansicht` and `Extra Feld 1–4`**: is there a status / Freigabe column? (§2)
   * otherwise it is only in the database

## 1. Roles

* Decided: one role `dean_of_studies` (faculty‑wide) + per‑description assignment `responsible_user_id` (not a role) → [Roles & Permissions](00c-roles-and-permissions.md)

- [ ] **Ask the staff:** are the people with MaMpf's existing `deans_office` flag (read‑only term overview) the same as the Studiendekanat who runs the handbook?
   * if yes: consider granting `dean_of_studies` together with it; the flags stay separate either way
   * → [Roles & Permissions](00c-roles-and-permissions.md#one-role-one-assignment)
- [ ] **Check (old data):** how many Module have Course Source "03 erstellt durch Dozent", per semester (recent terms)?
   * where: StudDekanin → ModulListe → filter **Quelle**, or the database dump (§0)
   * decided for v1: only the Dean creates descriptions; lecturers only edit their own
   * if the count is noticeable, ask the staff: "Lecturers sometimes created module descriptions themselves in the Dozent tab. Now the Studiendekanat creates them and assigns the lecturer, who fills them in. Is that OK?"
   * → [Roles & Permissions](00c-roles-and-permissions.md#changes-against-the-old-system), [Future Extensions](09-future-extensions.md#lecturers-create-descriptions)

## 2. Status & release

- [ ] **Where is the status stored in the old system?** (`created` / `checked` / `published`, Freigabe)
   * no button or field visible in the PDFs, not even in the Modul edit form
   * but it exists: Output_Html `draft=1` shows "nicht freigegebene" modules
   * needed to migrate the status; see §0 (Ansicht / Extra Feld, database dump)
- [ ] **Ask the staff: does `checked` affect the two status exports?**
   * exports (old and new): **Draft PDF** (all descriptions), **PDF / Official PDF** (`published` only)
   * should one depend on `checked` (e.g. a draft with only `checked` + `published`)?
   * until answered: `checked` is a progress marker only
   * → [Review & Publish](14-review-and-publish.md), [Module Editions](03-module-editions.md#status-lifecycle), [Export](17-export.md)

## 3. Base data & lookups

- [ ] **Tell the staff** (no question): Fachgebiet is now a fixed list in code (`subject_area` enum); a new value needs a developer
   * → [Migration](23-migration.md#base-data)
- [ ] **LSF‑Sortierung and LSF fields: still needed?** (LSF replaced by heiCO since SoSe 2024)
   * do not implement until answered
   * old data: 12 of 21 LSF categories unused → supports dropping it
   * → [Migration → Not migrated](23-migration.md#not-migrated)

## 7. Export & public pages

- [ ] **Old links:** which external websites use Output_Html (html / JSON), and which scripts / parameters do they call?
   * they must keep working or be switched to the new public pages
   * links use database ids (`id_modulhandbuch=13`) → need an old‑id → new‑page mapping or redirects
   * module links use `?code=…` (plus `semester`, `l`, `draft`): check whether `?code=MB1` or `?code=MB01` works, to map to `code` or `sort_key`
   * → [Old system: all screens](20-old-handbook-system-all-screens.md)

## 9. Mockups not yet on mock data

* Already on [mock data](../../mock_data/modulhandbuch/README.md): master data (modules, programs, program detail), descriptions list, description edit, handbooks list, handbook editor
* The rest still use their own inline data:

- [ ] **[Import report](../../mockups/modulhandbuch/import-report.html):** waits for the migration decisions (code clean‑up, placeholder codes, lecturer matching; see §3 and [Migration](23-migration.md))
- [ ] **[Index](../../mockups/modulhandbuch/index.html):** works as the start page; recheck texts and links once the other pages are final
- [ ] **[Public handbook](../../mockups/modulhandbuch/public-handbook.html)** (and [Public module](../../mockups/modulhandbuch/public-module.html)): unclear what the public pages should look like
   * no existing site to compare with yet
   * depends on the old‑links question in §7

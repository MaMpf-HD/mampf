# To Verify

Open points to recheck with the staff or in the old system. Each item links to where it comes from; when an item is answered, update that doc and tick it here.

## 1. Roles

Decided: one role `dean_of_studies` (faculty‑wide) plus the per‑description assignment `responsible_user_id` for lecturers (not a role) → [Roles & Permissions](00c-roles-and-permissions.md). Remaining assumptions are marked ⚑ there. To check:

- [ ] **Lecturer edits which descriptions?** Assumed: only those assigned to them (`responsible_user_id`) **and** not `published`. (The SoSe 2026 Dozent list IAML, IFML, MD1, MLC*, MLS*, MM*, SC* … fits "not released yet".) → [Old system: all screens](20-old-handbook-system-all-screens.md)
- [ ] **How did a description reach the old Dozent list?** Assumed: created centrally (semester copy or StudDekanin), then shown to the lecturer. Was the old Dozent `Neu` / `copy` / `delete` actually used? The new system drops them for lecturers.
- [ ] **Lecturer and status:** may an assigned lecturer mark a text as done (e.g. set `checked`), or only edit? Assumed: only edit.
- [ ] Is a **read‑only role** (e.g. Prüfungsamt, Studienberatung reading drafts) needed? Assumed: no, published content via public pages is enough.
- [ ] Who creates `Term`s in the host system? The target term must exist before "Prepare a term". → [Base Data](02-base-data.md#term-mampf-reused)
- [x] ~~Course Source "03 / 04 durch Dozent": set automatically?~~ → Yes: Course Source is not in the Modul edit form, so the system set it. New system derives it. → [Base Data](02-base-data.md#not-migrated)
- [x] ~~Who used the Course, Modulhandbuch and Output tabs?~~ → The Dean of Studies; same job as StudDekanin (tab Info texts). Git and Abfragen are dropped.
- [x] ~~Who is the handbook editor?~~ → No separate role; the Dean of Studies.
- [x] ~~Who publishes a handbook?~~ → The Dean of Studies.
- [x] ~~Viewer role?~~ → Dropped (see read‑only question above).
- [x] ~~Who releases?~~ → The Dean of Studies (StudDekanin Info: "modules are released"; Output Html: "must be released by the Dean of Studies").

## 2. Status & release

- [ ] Where is the status (`created` / `checked` / `published`, Freigabe) set in the old system? No button or field is visible in the PDFs, not even in the Modul edit form.
- [x] ~~**Who releases?**~~ → The Dean of Studies (Output_Html: "vom Studiendekan freigegeben"); also sets `created` / `checked`. → [Old system: all screens](20-old-handbook-system-all-screens.md), [Old Handbook System](00b-old-handbook-overview.md)
- [ ] What does `checked` change in export and views (e.g., a "checked + published" draft export)? → [Review & Publish](14-review-and-publish.md), [Module Editions](03-module-editions.md#status-lifecycle)

## 3. Base data & lookups

- [ ] Lookup values move from the UI into code (`subject_area` enum). Has a Fachgebiet / Course Cycle / Course Source value ever been added or renamed? Is it OK that this now needs a developer? → [Base Data](02-base-data.md#not-migrated)
- [ ] Code `Kurz` vs `Name`: equal except `MB01` / `MB1`, `ME09` / `ME9`, `MG01` / `MG1`, … Which one is the real code to keep (printed, used in URLs)? The module title only exists in the free‑text Info field, so `CurriculumModule.title` must be filled from Info (or from the newest `ModuleEdition` name). → [Old system: all screens](20-old-handbook-system-all-screens.md)
- [ ] Codes without Fachgebiet (ITA, SCAP, SCASP, SCMa, SCS), ~70 empty placeholder codes (MG*, MH*, …) and `TEST`: migrate, or clean up first? These become the flagged rows of the import report screen. → [Old system: all screens](20-old-handbook-system-all-screens.md)
- [ ] LSF‑Sortierung and LSF fields: still needed? (LSF replaced by heiCO since SoSe 2024.) Do not implement until answered. In the old data 12 of 21 LSF categories are unused, which supports dropping it. → [Domain Model](01-domain-model.md#old-system--new), [Module Editions](03-module-editions.md)

- [ ] Subject areas have DE/EN labels and a fixed order (`01 Mathematik / 01 Mathematics`, `02 Informatik / 02 Computer Science`, `03 Allgemeine Module / 03 General Modules`). Keep both labels and this order in the enum? → [Old system: all screens](20-old-handbook-system-all-screens.md)
- [ ] Study program expire date `2099-01-01` = "no end": import as empty `expires_on` and show "active"? The PO date only lives in the Info text; keep it there (`info`) or add a field? → [Old system: all screens](20-old-handbook-system-all-screens.md)

## 4. Module editions

- [ ] Is **one language per module description** enough (old: DE + EN box per field, usually only one filled)? → [Module Editions](03-module-editions.md)
- [x] Free‑text **`Kürzel`** in the Modul form: used: the IMS record (SoSe 2026) holds `IMS`, the printed DaCS handbook shows `IITS2, ITSec2` for `IITS2` → kept as `abbreviation`. → [Module Editions](03-module-editions.md). Still to check: where else it differs from the code.
- [ ] Is the email in **`Dozent (intern)`** reliable enough to match lecturers to users on import? → [Module Editions](03-module-editions.md#migration-from-the-old-system)

## 5. Handbooks & LaTeX

- [x] `heading_level` on `Section`: decided, chapter / section, both can hold modules; text‑only sections allowed; numbering continues after the intro's chapters. Source: printed MHB Informatik MSc DaCS (15.07.2026). → [Handbooks](04-handbooks.md)
- [ ] Is the chapter outline the same in the other handbooks (e.g. Informatik BSc: "Pflichtbereich" → "Pflichtmodule Informatik")? Check one printed BSc handbook.
- [ ] LatexLayoutListe: the same data as LatexElementeListe, or a different element type that is empty in the PDFs? → [Old system: all screens](20-old-handbook-system-all-screens.md)
- [ ] How exactly is the whole handbook PDF assembled (Header + Intro + Gruppierungen + Footer)? → [Old system: all screens](20-old-handbook-system-all-screens.md)

- [ ] Section order: old Gruppierungen are ordered by a number prefix in their short name (01, 02, 03, 06, 07, gaps), module positions are sort keys with gaps (1, 2, 5, 6, 8, 12, …). Assumption: drag‑to‑reorder replaces both, and the import keeps only the **order**, not the numbers. Do the numbers mean anything else (e.g., printed chapter numbers)? → [Old system: all screens](20-old-handbook-system-all-screens.md)

## 6. Cloning

- [ ] Must "Prepare a term" be **idempotent** (safe to run twice)? → [New Handbook](00a-new-handbook-overview.md#design-tenets)

- [ ] Code swap between terms: WS 2026/27 lists **MLat** where SoSe 2026 listed **ILat** (done by hand). Should "Prepare a term" handle this (e.g., a `replaced_by` link on `CurriculumModule`), or does it stay a manual remove + add? → [Old system: all screens](20-old-handbook-system-all-screens.md)

## 7. Export & public pages

- [x] ~~Output format?~~ → **PDF** (old system has Draft PDF / PDF / single module PDF buttons). → [Export](17-export.md)
- [ ] Does anyone **edit the generated LaTeX by hand** before printing (old Output → Latex)? If no: no source download (E5), and the engine can be Typst. → [Export](17-export.md#rendering-engine)
- [ ] Do module texts contain **LaTeX markup** (formulas, tables, `\newpage`, …)? How much? Decides the Markdown conversion and the engine. → [Export](17-export.md#rendering-engine)
- [ ] **Studienverlaufspläne** in the old Intro: plain LaTeX tables or graphics? Can they become Markdown tables or an uploaded image/PDF? → [Handbooks](04-handbooks.md)
- [ ] **Old links:** which external websites use Output_Html (html / JSON), and which scripts / parameters do they call? They must keep working or be switched to the new public pages. Links use database ids (`id_modulhandbuch=13`), so we need an old‑id → new‑page mapping or redirects. → [Old system: all screens](20-old-handbook-system-all-screens.md)

## 8. Dropped features

- [ ] **Abfragen** (raw SQL with Excel export) belongs to the generic "Portfolio" framework (`portfolio.iwr…`), not to the handbook. **Planned: drop it** (replaced by filters + CSV export). Confirm nobody uses stored queries (the list is empty in the PDFs). → [Old system: all screens](20-old-handbook-system-all-screens.md)
- [ ] **Git Export**: OK to replace by export snapshots ([Future Extensions](09-future-extensions.md))?

## 9. History

- [ ] Full history (old → new per change) or only "created / updated by"? Decides whether History flows Hi3 / Hi4 are possible. Is the old `History` field (old / new per field) actually used? → [History](18-history.md), [Domain Model](01-domain-model.md#cloning-export-access)
- [ ] **TODO after the decision:** define the History model (e.g., `versions` table) in [Domain Model](01-domain-model.md) and add `versions.json` to the [mock data](../../mock_data/modulhandbuch/README.md), matching the existing records (field changes, status changes, structure events like "IAD removed from Wahlmodule Informatik").
- [ ] **Mockups with history** (update once `versions.json` exists): [Description edit](../../mockups/modulhandbuch/description-edit.html), [Handbook editor](../../mockups/modulhandbuch/handbook-editor.html) (History panel), [Study program detail](../../mockups/modulhandbuch/study-program-detail.html) — for now these show only created / last changed / published from timestamps, or a placeholder. [Curriculum module detail](../../mockups/modulhandbuch/curriculum-module-detail.html) also has a history block and is not on mock data yet (see §10).

## 10. Mockups not yet on mock data

Already on [mock data](../../mock_data/modulhandbuch/README.md): master data (modules, programs, program detail), descriptions list, description edit, handbooks list, handbook editor. The rest still use their own inline data:

- [ ] **[Handbook front matter](../../mockups/modulhandbuch/handbook-front-matter.html):** unclear what this page must cover. Recheck against the old Latex Elemente (Header / Intro / Footer) and [Handbooks](04-handbooks.md) (`title`, `subtitle`, `issue_date`, `intro`, `outro`) before converting.
- [ ] **[Import report](../../mockups/modulhandbuch/import-report.html):** waits for the migration decisions (see §3 and §4: code clean‑up, placeholder codes, lecturer matching).
- [ ] **[Index](../../mockups/modulhandbuch/index.html):** works as the start page; recheck its texts and links once the other pages are final.
- [ ] **[Public handbook](../../mockups/modulhandbuch/public-handbook.html)** (and [Public module](../../mockups/modulhandbuch/public-module.html)): unclear what the public pages should look like; no existing site to compare with yet. Depends on the old‑links question in §7.
- [ ] **[Curriculum module detail](../../mockups/modulhandbuch/curriculum-module-detail.html):** convert after the History decision (§9), since a large part of the page is history.

## 11. Rights per screen (next step)

The mockups have a **"Log in as"** switch (users from `users.json` + "Not logged in"). It now applies `permissions.json` (see step 4).

- [x] **1. List actions and visible info, screen by screen.** → [Roles & Permissions → Rights per screen](00c-roles-and-permissions.md#rights-per-screen). Each item refers to the old screen it comes from.
- [x] **2. Check against the old screens** who could do what (per old tab). → [Rights per screen → Check against the old tabs](00c-roles-and-permissions.md#check-against-the-old-tabs). New open points below.
- [x] **3. Save the rights as data:** → [`permissions.json`](../../mock_data/modulhandbuch/permissions.json), format in the [mock data README](../../mock_data/modulhandbuch/README.md#permissions): per screen → action → who: Dean of Studies, assigned lecturer, other logged-in user, not logged in. Some rights are conditions, not yes/no (e.g. lecturer: "own description and not `published`"), so store a condition key.
- [x] **4. Use it in the mockups:** → [`login.js`](../../mockups/modulhandbuch/login.js), loaded by every page. the "Log in as" switch reads `permissions.json` to show / hide / disable actions and pages (replaces the `viewer` placeholder mode).

Open questions from step 1 (assumed answers in [Rights per screen → Decisions](00c-roles-and-permissions.md#decisions-taken-in-this-step)):

- [x] ~~Logged-in user without role or assignment: sees only the public pages?~~ → Yes. Management screens need the role or an assignment.
- [x] ~~Do lecturers see the handbooks their descriptions are in?~~ → Only the list of handbooks that use their description (names + status). They cannot open a handbook, since it also shows other lecturers' modules.
- [x] ~~Do lecturers see internal remarks, source and responsible?~~ → Yes, read‑only: they belong to the description.
- [x] ~~Draft PDF of a handbook~~ → Dean of Studies only. Lecturers preview their own description in description edit (Preview tab, PDF).
- [ ] **Public pages** (handbook and module, incl. draft preview): not designed yet, assumption kept (drafts Dean only).
- [x] ~~Import report: Dean of Studies only, or MaMpf admins too?~~ → Dean of Studies only for now; migration is not designed yet.
- [x] ~~No "New description" on the descriptions list (old `Neu`)?~~ → Add it, as the old `Neu` (Dean of Studies only).

Open questions from step 2:

- [x] ~~Old Dozent list showed **all** descriptions of the semester. Should lecturers see all of a term?~~ → No, only the descriptions they are in charge of.
- [x] ~~Old Dozent edit form is not in the PDFs: which fields could a lecturer change?~~ → All fields of the description. New: all text fields + remarks; responsible stays with the Dean, status too.

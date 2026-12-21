# Review notes (file-by-file pass, 2026-12-20)

Changes to make later. One section per file; contradictions across files at the end.

## ⚠ MAIN ISSUE: study program + PO = one `HandbookSeries` (to make visible everywhere)

* **Rule (decided 2026-12-21):** one `HandbookSeries` = one study program **under one PO (Prüfungsordnung, examination regulations)**. A new PO → a new series. Old and new PO can run in the same term (two handbooks for one program; e.g. SoSe 2022 `MHB_Informatik_BSc_100_SS2022.pdf` + `…_SS2022_neuePO.pdf`). The PO end = `expires_on` of the series
* **Why it is a main issue:** nothing in the old system names the PO as a value; it lives only in Modulhandbuch `Name` ("alt") and `Info`; staff and the docs say "study program" for both "Informatik BSc 100%" and "Informatik BSc 100% alt"; the old data is not even consistent (Mathematik BSc 100%: one record for two POs ⚑)
* **To do**
   1. **Requirement**: add to 00a (Base data), e.g. "R-BD-x MUST: A study program under one PO is one handbook series; a new PO is a new series; several POs of one program can be active in the same term; each series has its own expiry (end of its PO)". Mark ⚑ until staff confirm
   2. **Ask the Studiendekanat** (see "Questions for the Studiendekanat"): confirm the rule; how they set up a new PO today; whether Mathematik BSc 100% really has one record for two POs
   3. **Mockups must show it** (study programs list, program detail, New handbook, Prepare a term, handbooks list): show the PO next to the program name (from `name` / `info`), make "alt" / expired series visible, show when two series of the same program are active in one term, show the expiry date
   4. **Docs**: state the rule once, prominently, in 01 (Stable vs. per term) and 02 (HandbookSeries), with the Informatik BSc example tree; glossary entry for PO
   5. Re-ask / re-check after the mockups are updated

## 00-overview.md

* Design tenets → Reused from MaMpf: remove the bullet "nothing else: `Course` / `Lecture`, `Subject` / `Program` / `Division` are created freely and not verified"
* Rest: OK

## 00a-requirements.md

* R-MI-4 (migrate the description status): change priority from `MUST ⚑` to `⚑` (not verified), like R-PU-7; the old status location is still unknown
* COULD is defined but never used; drop it from the legend or use it
* R-PU-7 (look of the public pages) has no priority, only ⚑; give it one (at least SHOULD)
* R-RP-2: may keep "release right"; 00c is its source (see cross-file issue "Release right")
* Drop the "Designed in" column: it makes the table too wide; the design pages link back to the requirements anyway
* R-BD-11 (LSF) is "not yet", not "never"; consider a LATER priority. ~~R-RO-4~~ → firm WON'T (see 09)
* **Handbook status**: replace R-RP-5 / R-RP-6 / R-RP-8 with one requirement, e.g. "R-HB-x ⚑ Handbook status (draft / published) is **not verified**; features that depend on it are not implemented or considered yet. If it is implemented later, consider: …" (list from "Published → Handbook" below). Remove every other mention from the docs (see list there)
   * Mention briefly in that item: the stable public URLs (`/modulhandbuch/<short_name>`, `/modulhandbuch/module/<code>` = "newest **published** term", 02 / 19, R-PU-4) depend on it; with a status they would follow the newest published handbook, without one the rule is still open
* **Add the `internal_remarks` decisions as requirements** (2026-12-21):
   * Roles: "Only the Dean of Studies edits `internal_remarks`; the assigned lecturer sees them read‑only" (next to R-RO-2, which says what the lecturer may edit)
   * Migration: "The old 'Dozent (intern)' text is migrated together with 'Bemerkungen' into `internal_remarks`" (in the R-MI group, so the rule lives only with the migration)
* R-DE-4 (one language per description): **keep as is** for the text (one text language, no translations). Real handbooks have one language each; a German-taught module in an English handbook (DaCS) has German text under English labels. **Update 2026-12-21:** the printed "Language" row is a separate free‑text field (`teaching_language`, see 22), because a module can be taught "German or English". Add this evidence to the requirement; the ⚑ can go once staff agree (or now, if the observed handbooks are enough)

## 00b-old-handbook-overview.md

* Yearly flow step 1 (Copy): remove the note "copies show `tst_create` = `tst_change`, user `[X]`"; it adds nothing
* Yearly flow step 3 (Review and release): mark the whole step ⚑ to be verified (how review, release / publish and the status change work in the old system is unknown; same unknown as R-MI-4)
* "How a handbook is stored": remove the count ("Four kinds of records …"); it does not match the table
* "How a handbook is stored": reorder the table to Modul, Modulhandbuch, Latex Element, Gruppierung, Zusammenstellung (the module comes first)
* Gruppierung [1537] example: long for one record; move to 20 (All Screens → Gruppierung)
* Move "Problems and what changes" up, right after the tabs table: it explains why the rest of the docs exist

## 00c-roles-and-permissions.md

* "MaMpf's role system" note: remove the detail ("boolean flags on `users`, checked by a CanCanCan ability …"); just say: suggested to implement with `HandbookAbility`
* Keep the release right here: 00c must list **every** role and permission, so later checks need only this file. Other docs may mention it too
* Assigning a lecturer (`responsible_user_id`): only the Dean of Studies, any user incl. herself; say so explicitly
* **MaMpf admins get no handbook rights.** Admin = technical only (set the `dean_of_studies` flag, manage `Term`s); no editing of content, no override of the Dean. Remove "MaMpf admins keep their usual override"; check 02 / 11 / 16, which say "the Dean of Studies is one [of the MaMpf admins]"

## "Published": module edition vs handbook (discussed 2026-12-20)

### Module edition: `published` = a status change

* **What it means**: one step of the description status `created` → `checked` → `published`, set by hand by the Dean. `published` = the old **Freigabe** (release)
* **Old system**
   * One status per Modul (Code + Semester), shared by every Modulhandbuch of that term
   * Evidence is thin: Output_Html says module data must be released by the Studiendekan; only released Module go into the PDF and the public scripts; Dozent `edit` only on rows that look unreleased
   * ⚑ No release button or field in the screenshots; the names `created` / `checked` / `published` are not confirmed (00b step 3, R-MI-4)
* **New system**
   * `ModuleEdition.status`, same three values, same manual flag; saving never changes it
   * `published` → in the official PDF and on public pages; the lecturer can no longer edit it
   * `checked` now has a meaning: in the draft PDF (old Draft PDF held all descriptions)

### Handbook: `published` = new, did not exist in the old system

* **Old system**: no status for a handbook in a term; there is no record for it at all (only the selector pair Modulhandbuch → Semester). Expire Date is per program, not per term
* The real "publish" happened **outside** the system: type "Fassung vom …" into the Intro LaTeX → generate the PDF → upload it to the faculty website as the "aktuell" file
* **New system**: `Handbook.status` `draft` / `published` + `issue_date` (R-RP-5, R-RP-6, R-RP-8) were **created** by us, source "new"
* **Decided for now (2026-12-20): a handbook has no status.** It is not verified; the docs only say "a handbook may get a status later"
   * Requirements: one ⚑ item (see 00a above), with the points to consider if it is built
   * Remove everything else that depends on it. Found so far:
      * 00a: R-RP-5, R-RP-6 (issue date required before publishing), R-RP-8 (publish a whole term), R-HB-10 (published handbooks editable / delete blocked), R-PU-4 ("newest **published** term"), R-EX-7 (official PDF of a draft handbook)
      * 01: `Handbook` row "status (draft / published)"
      * 04: `Handbook#status`, `published_at`; destroy "blocked while `published`"; cloning "resets `status: :draft`, `published_at`"
      * 12: H3 (delete only `draft`, banner on published handbooks)
      * 14: handbook half (R4 Publish, R5 Unpublish, R6 Publish the whole term, S3 dialog, "Handbook status" row in the flag table)
      * 16: "New handbook: `draft`"
      * 17: E2 "Draft handbook: as a preview … everyone else only for `published` handbooks"
      * 19: "published `Handbook`s", "newest published term", Pu7 warning "if not published yet"
      * 21: handbooks list status column / filter, editor "Publish / unpublish", banner "published: changes are live", public pages rows
   * **Follow-up**: without a status, decide (a) what makes a handbook visible on the public pages (e.g. any handbook with ≥ 1 published description, as the old scripts); ~~(b) `issue_date`~~ → decided: stays, set by hand (see 04)

| | **With** a handbook status | **Without** a handbook status |
|---|---|---|
| What decides "public" | The Dean clicks Publish | Any handbook with ≥ 1 published description (as the old scripts) |
| After "Prepare a term" | New term stays invisible until published | New term is visible at once, because copies keep `published` (see 03) |
| Public "newest term" | Stays on the last finished handbook | Jumps to the half-finished new term |
| Issue date | A field, asked for on publish | Only typed on the title page, as today |
| Re-issue in the same term | Publish again with a new date | Nothing to do; the change is live at once |
| Effort | One more step per handbook (or per term) | None |
| Fits when | The system **replaces** the website upload (public pages, stable "current PDF" link) | Staff **keep uploading** PDFs to the website; our public pages are secondary |

* Lean (before the decision above): keep it if the system replaces the website upload; otherwise drop it. Keep this table as the "if implemented later" input for the requirement

### What the faculty websites show (searched 2026-12-20)

* Only **official PDFs**, no HTML handbook pages, no use of the old `OUTPUT/…php` scripts found (does not prove none exist → R-PU-5 ⚑ stays)
* informatik.uni-heidelberg.de: one stable "aktuell" PDF per program (`pdfs/mhbs/MHB_Informatik_BSc_100_aktuell.pdf`), older terms in yearly folders (`mhb2023/…_2023-24_WiSe_altePO.pdf`, `mhb2024/…_2024-25_WiSe.pdf`)
* mathinf.uni-heidelberg.de: handbooks as documents in its CMS backend
* No draft PDF, no single-module pages found publicly

### Issue date ("Fassung vom")

* Title pages: "Fassung vom 15.07.2026 zur Prüfungsordnung vom 26.03.2015 …, **Rückwirkend für das Sommersemester 2026**" (Informatik BSc 100%); MSc AI alt: "Fassung vom 07.02.2024 … Rückwirkend für das Wintersemester 2023/24"
* → A version is **issued** at a date, often during or near the end of its term, and valid retroactively. Probably after a committee approves it (not named in the PDF ⚑)
* → **More than one Fassung per term** happens: an older index copy of the same "aktuell" file read "Fassung vom 15.4.2026"; the live file reads 15.07.2026; the file is simply replaced
* Consequences
   * `issue_date` = the "Fassung vom" date, **not** the term start; it is not the validity (validity = the term, "rückwirkend" text stays in `intro`)
   * Re-publishing within a term must be easy (new date, re-export); only the latest Fassung is kept in the system; older ones live on the website (R-EX-8 snapshots stays WON'T while staff keep the PDFs)
   * **Migration**: `issue_date` = Semester `Start` (23) gives wrong dates; better read "Fassung vom" from the title page in `intro`, or leave empty and report (`issue_date` is set by hand, see 04)
* Also seen: BSc Mathematik handbook says courses are held in the language of their description ("bei englischer Beschreibung auf Englisch. Ausnahmen sind möglich.") → supports R-DE-4

### Questions for the Studiendekanat

1. Should the new system **replace the website upload** (public page + stable current PDF link), or do you keep uploading PDFs?
2. Who approves a new Fassung, and when? Is there a fixed moment per term?
3. When a new term is prepared, should students still see the previous handbook until the new one is issued?
4. Do external sites still use the old html / JSON scripts? Which ones?
5. **(Main issue)** Is "one study program under one PO = one Modulhandbuch / handbook series" right? How do you set up a new PO today (rename the old one to "alt" and create a new one, or the other way round)? Does Mathematik BSc 100% really use one record for two POs (2015 and 2022)?
6. What does `Expire Date` do in the old system (is an expired Modulhandbuch skipped by "copy to next Semester")?

## 01-domain-model.md

* Intro: keep only "Fields and behavior: in the sub‑chapters"; remove the other sentences
* "Stable vs. per term": OK, plus make both definitions explicit at a glance (next to the table):
   * **`HandbookSeries` = one study program + one PO (Prüfungsordnung, examination regulations)**, over all terms; e.g. "Informatik BSc 100% alt" = Informatik BSc 100% under the PO of 26.03.2015
   * **`Handbook` = one `HandbookSeries` + one `Term`**; e.g. "Informatik BSc 100% alt, SoSe 2023"
   * A new PO → a new `HandbookSeries`, never a change to an existing one
* Remove the first flowchart (mixes records with steps; the ERD shows records, 10 shows steps)
* **Namespace**: rename `Handbook::` → `ModuleHandbook::`; model names stay (`ModuleHandbook::Handbook`, `ModuleHandbook::HandbookSeries`, …). Update every doc and the table names (`handbook_*` → e.g. `module_handbook_*`)
* Entities table: split into "Data" (models) and "Services & permissions" (EditionCopier, CloneService, Exporter, HandbookAbility); "Created / changed" is not an entity → a line under the table
* `Handbook` row: drop "status (draft / published)" (see "Published → Handbook")
* `HandbookAbility`: MaMpf admins get no override (see 00c)
* **Drop `HeadingSuggestion`** (01 entities, 22 Headings, 18 History table, 04 Section `title` "picked from a suggestion"). A section has one title in its handbook's language; no DE/EN pairing in a table is needed
* **Decided: section title suggestions from an enum in code** (2026-12-20, clarified 2026-12-21), replaces `HeadingSuggestion`
   * An enum in the code base (not a DB column), e.g. `compulsory`, `elective`, `interdisciplinary`, …; each value has a German and an English suggested title (labels via MaMpf i18n `de` / `en`)
   * The title field offers these texts in the handbook's language; picking one fills `Section#title`; the Dean can still edit or type any title
   * `Section` stores **only the text** (`title`); **no `kind` column**
   * New suggestion = a code change (same as `subject_area`)
   * Later, if grouping / sorting sections is needed, the enum is the central place to start from (a stored `kind` could be added then)
   * Update 01, 04 (Section `title` "picked from a suggestion" → "suggested from the enum"), 22 (Headings), 18 (drop `HeadingSuggestion` from the History table)

## 02-base-data.md

* **Term section**: keep only a short list of old example values that shows why MaMpf's `Term` fits (old Semester: Kurz `2026/27 WiSe`, Name `Wintersemester 2026/27`, Start / Ende; 2013 SoSe … 2030 SoSe). Remove the rest (used‑by table, Start / Ende note, who creates terms, "Prepare a term" note)
* **Remove "Not reused from MaMpf"**: already said in 00 / 01; not important here
   * Fix what points to it: "Considered and rejected" row "Reuse MaMpf `Program`" (give a one-line reason or drop the row), and links `02-base-data.md#not-reused-from-mampf` in 00-overview and 01
* **Public URL lines** (HandbookSeries "Used for", CurriculumModule "Used for"): remove "= newest published term"; moved into the handbook-status requirement in 00a
* **Merge repeated text**
   * HandbookSeries: the expired rule is in both "Used for" ("Retires an old PO") and "Behavior" ("Expired: …"); keep it once
   * CurriculumModule: merge "Usage" into "Used for"; the IAD (BSc 100% / 50%) and MA4 (German → English) examples appear in both
* **Make "HandbookSeries = one program + one PO (Prüfungsordnung)" explicit** in the HandbookSeries section (today only one short line in 01 / 02, with "PO" unexplained)
   * Say it in one sentence at the top: a series is **not** per term; it collects the handbooks of one program + PO over all terms; the per-term record is `Handbook`
   * Add a small example: the three Informatik BSc series (PO 3.7.2012 · PO 26.03.2015 "alt" · new PO 05.10.2022), each with a few of its handbooks per term, as a tree
   * Say where the PO lives: not a column; it is the reason a separate series exists; its date is in `name` ("alt") and `info`; the per-term truth is the title page in `Handbook#intro`
   * PO amendments ("letzte Änderung vom …") do not create a new series; staff update `info`
* **Add `CurriculumModule#title`** (optional, internal, never printed)
   * Why
      * The printed name lives on `ModuleEdition` and changes per term, even its language (MA4 "Lineare Algebra I" → "Linear Algebra I"); staff still need one fixed working name to recognise a module in lists, search and "Add module"
      * `latest_name` is only derived from the newest edition: empty for modules without editions (~70 placeholders, new modules), and it jumps when the newest term renames or switches language
      * Old practice: the title was only typed into `Info` ("Umbenennung von …", "Ivan Titov, ab SoSe 2026 im MHB"), mixed with other notes
   * How: free text in any language; shown next to `code` in lists and search; fall back to `latest_name` when empty
   * Cost / risk: one more field that can go stale; never printed, so a stale title cannot reach a PDF
   * Migration: leave empty (`Info` is not parsed); fill on demand

## 03-module-editions.md

* **Status diagram**: replace the 6-arrow state diagram with one sentence: "any value can be set directly"
* **Race condition box**: remove the details; leave a short "⚠ keep in mind: race condition on clone / find‑or‑create" tag. Cloning a program into a term happens once; preventing races is a normal implementation duty
* **Decided: a copy keeps the source's `status`** (2026-12-20; briefly "start as `created`", reverted the same evening). Staff want everything copied exactly as it is. Applies to every copy: "Prepare a term" / clone (C1–C4) **and** "Copy from earlier term" (H8, New description). Resolves the cross-file contradiction
   * `EditionCopier`: as 03 already says (copies everything incl. `status`, sets `cloned_from`; an existing edition is returned untouched); no change in 03 / 16 / R-CL-2 / 01
   * **Update 12 H8**: "Copy from SoSe 2026 → created (status `created`)" → the copy keeps the source's status
   * Why not `created`: a term has ~140–180 modules; resetting would force the Dean to re-check / re-release all of them every term, and the draft PDF of a fresh term would be mostly "not checked yet" lines
   * Consequence to state in 14 / 16: copied `published` descriptions are released in the new term at once; what needs review after Prepare a term = the "edited since copy" filter (L3), not the status
* **EditionCopier "New copy" bullet**: keep "everything as it is"; drop the list of copied fields (language, name, abbreviation, …, status) and the "inactive modules copied too" line. List only what **differs** from the source: `term` (target term), `cloned_from` (= source), `created_by_id` (user who ran it), `updated_by_id` (empty), timestamps (new)
* **Why one language**: add the DaCS example: an English program whose handbook still lists German modules with German text (IT‑Sicherheit 2 / 3; "Language: Deutsch" under English labels)
* ⚑ **`exam_modalities` (Prüfungsmodalitäten) is stored but never printed**
   * Old Modul form: has "Prüfungsmodalitäten (DE / EN)", filled e.g. for IMS SoSe 2026
   * Old single-module PDF (IACO) and the current printed handbook (Informatik BSc 100%, module pages): **no such row**; "Vergabe der LP" only refers to the general chapter "1.5.3 Prüfungsmodalitäten" in the intro
   * The exam form (oral / written / presentation) reaches the reader through "Vergabe der LP und Modulendnote" = `credit_award` (e.g. IACO: "a graded oral examination"); "Prüfungsschema" = `exam_scheme` is only a count ("1+1")
   * **Decided for now (2026-12-20)**: keep the field and migrate its data as it is; whether it is printed is **not considered now** (⚑)

## 04-handbooks.md

* Remove the handbook-status parts (`status`, `published_at`, destroy "blocked while `published`", "status independent of edition status / visible on public pages", cloning "resets `status: :draft`, `published_at`"); see "Published → Handbook"
* **Decided: `issue_date` is set by hand by the Dean** (2026-12-20); a plain management field ("Fassung vom"), nullable, **not** tied to any publish step (the old system had none). Drop "set when publishing (default today)"; cloning **keeps** it (decided 2026-12-21, see 16). Closes follow-up (b) under "Published → Handbook"
* Section `title`: "picked from a suggestion" → "suggested from the enum in code" (see 01); no new column
* Remove the ERD at the end (same as 01; link to 01 instead)
* Remove the "Glossary (Handbooks)" box (repeats the "What it represents" boxes)
* Keep as is: numbering rule (also in 22) and "Delete with entries" (also 12 H7) may stay in both places; `Registration::Item` comparison stays (developer doc)
* Namespace / table names: see 01

## 09-future-extensions.md

* **Remove "Export snapshots"**: each term already has its own description (`ModuleEdition`) and handbook; that is all staff want. 00a R-EX-8 stays WON'T, drop its link to 09
* **Remove "Lecturers create descriptions"**: the Dean creates every description; lecturers only update the text of their own (decided). 00a R-RO-4 stays a firm WON'T (not "LATER"; overrides the 00a note above); drop the link to 09 from 00c
* **Remove "Enforced review workflow"**: one Dean; a fixed order / reset on edit would only constrain her. 00a R-RP-10 stays WON'T; drop its link to 09 (14 release box mentions it)
* **Keep "Link to MaMpf `Lecture`"**: the only remaining entry
* Compare with previous term: **not** added (too much information, not wanted); 00a R-DE-6 → WON'T
* **Add "Handbook status (draft / published)"** as an open idea: ⚑ not decided whether it is needed (see "Published → Handbook"); link to the ⚑ requirement in 00a
* **Add "Section grouping by kind"** (decided 2026-12-21), elaborated:
   * Today: section titles are suggested from an enum in code (e.g. `compulsory`, `elective`, `interdisciplinary`, …, each with a German and an English text); only the chosen / typed **text** is saved in `Section#title`
   * Idea: also save **which** suggestion was picked, as a small stored value on `Section` (e.g. `kind`, with `other` for typed titles). The enum in code is the single source, so adding the column later is easy
   * What it would allow: list or filter sections of the same kind across handbooks ("all elective sections of WS 2026/27"), sort or group sections by kind, check that every handbook has a compulsory section, reports over programs
   * Cost / risk: the saved kind and the typed title can drift apart if the title is retyped; existing sections need a kind (from a title match, else `other`)
   * **User's view:** a good thing to have, but no concrete use case yet; low expectation that it will be needed
* **Add "Successor ID between curriculum modules"** (decided 2026-12-21; replaces the name `replaced_by_id`), elaborated:
   * Today: when staff replace a module by a new code (IOPWR → IOPSC, ISWÖk → ISWEco), the only link is free text in both `info` fields; they do it themselves (F1 + F2 + F3)
   * Idea: an optional field on the old `CurriculumModule` pointing to its successor (`successor_id`), set by the Dean
   * Claude's use cases: the module detail page shows the whole history across both codes (IOPWR's descriptions up to SoSe 2017, then IOPSC's); the public page of an old code can point to the new one; "Add module" can hint "IOPWR was replaced by IOPSC" when someone searches the old code; the migration could fill it where `info` clearly says "Umbenennung in …" (reported, not guessed)
   * Cost: one nullable field and a picker; staff must remember to set it
   * **User's view:** not sure the staff want it; ⚑ ask the Studiendekanat

## 10-end-to-end-workflow.md

* Step 4 (Review & publish): mark "publish a handbook" as ⚑ not verified (see "Published → Handbook")
* **Reorder the steps** to follow a real term (base data is rare; a term starts with cloning):
   1. Base data (11): curriculum modules, study programs, LaTeX layouts; once / rarely
   2. Cloning (16): prepare the next term
   3. Handbook building (12): adjust intro, sections, module entries
   4. Description editing (13): edit descriptions, compare with the previous term
   5. Descriptions list (15): find what changed since copy, filter, bulk status, CSV, clean up
   6. Review & publish (14): description status / release
   7. Export (17): draft / official PDF, single module PDF, source
   8. Public pages (19)
* History (18) stays out of the list: not a step, only the four created / updated fields
* "Conventions on these pages" box: list every flow-ID prefix (F, P, LL → 11; H → 12; D → 13; R → 14; L → 15; C → 16; E → 17; Pu → 19)

## 11-base-data.md

* F1, F1b, F4: OK
* **F3**: deactivate / reactivate changes only `active`, nothing else. Keep the effect sentence ("hidden in Add module, existing handbooks keep it"); the `info` note is optional and done via F2, not part of F3
* **Remove F5 completely** (decided 2026-12-21). It is not a rename and not a feature: a new version of a module = F1 (create) + F2 (`info` note) + F3 (deactivate the old one), done by staff themselves, as in the old system (IOPWR → IOPSC: new code + two `Info` notes). No tip, no extra flow
   * Old practice (Code `Info`): IOPWR → IOPSC (SS17, German → English title), ISWÖk → ISWEco, IOAB → IORIU, IRDB → ISTDB, IOML → IACO, ISW → ISE, INCS → IMSN; the old Code record was never renamed, a new one was created
   * "Rename" stays for real renames only (see open question below); F2's "a rename = new module (F5)" must be reworded
   * The new model needs no new code for a language / printed-name change (name and language live on `ModuleEdition`); staff may still create a successor code if they want
* **Decided (2026-12-21): keep `HandbookSeries` = one study program + one PO** (current design = old Modulhandbuch record). Considered and rejected for now:
   * B: `StudyProgram` → PO version → `Handbook` (extra level; old system has no program record)
   * C: series = program only, PO stored per `Handbook` (unique on program + term + PO; loses the central expiry)
   * Evidence: old system keeps one record per program + PO (Informatik BSc 100% / "… alt", SciComp MSc / "… old"); both POs run in the same term for years (SoSe 2022: `MHB_Informatik_BSc_100_SS2022.pdf` + `…_SS2022_neuePO.pdf`). Exception: **Mathematik BSc 100%** has one record across PO 2015 → PO 2022 (175 Gruppierungen; `Info` updated) ⚑
   * Keep `expires_on` on the series = the end of that PO (old `Expire Date`)
* **Expiry must be visible in the mockups** so staff notice it: study programs list (expired badge / filter), study program detail (expires on), handbooks list, "Prepare a term" (expired programs not offered, or greyed "expired"), new-handbook form
* ⚑ **To check in the old system (user can look)**: what `Expire Date` does there (does "copy to next Semester" skip expired Modulhandbücher? public scripts?); how a new PO was set up (rename old → "alt" + new record, or the other way round); Mathematik BSc 100%: one record across two POs, did both POs ever run in the same term?
* **P4 (New PO replaces old PO): remove as a flow** (decided 2026-12-21), same reason as F5: it is only a recipe. **Keep a short recipe** in its place, e.g. "How to handle a new PO (Prüfungsordnung)": create the new program (P1) · optionally rename the old one and set its expiry (P2, P3), named as staff like · create its first handbook empty (H1) and add sections / modules; module descriptions of that term already exist and are linked, not retyped (H8)
   * Renaming the old program ("… alt") and setting its expiry is the staff's own choice (P2, P3); the docs do not prescribe a naming
   * Creating the new program = P1
   * Its first handbook is a **separate step** in Handbook Building, not part of P4: New handbook → new program + term → Start empty (H1)
   * **Decided: no cloning from another program** (2026-12-21). Cloning is only within the same handbook series, into another term (H2, C1–C4). Remove "or of another program for a new PO" from 16 C4 and the P4 link in it
   * ~~Which series keeps the plain `short_name` / public URL~~ → staff decide by how they name / rename; no rule needed
* **Corner case, no special handling**: an old-PO program whose last valid term has passed is expired → "Prepare a term" does not offer it, so it is simply not cloned (P3). Nothing else needed
* **LaTeX layouts** (agreed): L4 warning "Used by 12 handbooks, 4 of them published" → drop "4 of them published" (handbook status); renumber in reading order with the new prefix: LL1 manage, LL2 edit in use (11), LL3 pick, LL4 new handbook / clone (12)
* Suggested, not yet confirmed: Term hint → "ask a MaMpf admin to create the term" (admins only do technical things); add `title` to F1 / F2 fields and as a column in S1; show `info` in S1 (column or optional column)
* ~~⚑ Open: what does a real **rename** of a module mean~~ → **decided: a rename is just editing the name field**, like any other field; no special flow, no special effect (2026-12-21)
* (old text) what does a real **rename** of a module mean, and is it allowed? Printed name → per term on `ModuleEdition` (no module flow needed); internal `title` → editable (F2); `code` → locked once descriptions exist (public URLs, old handbooks). Decide whether the Dean may correct a locked code (e.g. a typo), with a warning that public links change
* ~~Copying text into a successor's first description~~ → not needed: staff start empty and paste the text themselves (H8 "Copy from earlier term" stays same-code only)

## 12-handbook-building.md

* H2: OK as is (clone = same series, another term); no "another program"
* H3: drop "only `draft`" / banner (handbook status); delete is always allowed with the existing confirmation
* H5: the title field offers suggested texts from the enum in code (see 01); picking one fills the title in the handbook's language; typing is still possible. Only the text is saved; no extra field or step
* H8 table, row "Missing, earlier term has one": result per option: **Copy** keeps the source's status; **Empty** starts `created`
* `issue_date`, title, language in the editor header: edited like any other field; no extra flow
* L2 / L3 → LL3 / LL4 (see 11)

## 13-description-editing.md

* **Merge D2 and D3 into one "Save"** (decided 2026-12-21): edit fields → Save; the status never changes; nothing else happens
* **Drop the save dialog for published descriptions** (D3 dialog, screen S3): the "Used in" panel on the page already shows every handbook that uses the description; no second reminder. Whether a description is published only matters at export
   * Update: 00a R-DE-5 ("Before saving … show every handbook it changes") → "The edit page shows every handbook that uses the description ('Used in')"; 14 R3 (points to D3); 21 Description edit row "Save dialog 'published: change is live in …'"
* **`internal_remarks` (decided 2026-12-21)**
   * Only the Dean edits it; the assigned lecturer sees it read‑only (content is Dean related: old Bemerkungen like "ab WS 24/25 im MHB, Neugestaltung von Optimization for Machine Learning")
   * Update 00c (actions table / changes table: lecturer edits "all fields incl. remarks" → "all fields except remarks"; remarks read‑only), 21 (Description edit row "Internal: remarks" `own·draft` → R)
   * Migration keeps copying the old "Dozent (intern)" text together with Bemerkungen into `internal_remarks` (respect the old data), but say so **only in 23 Migration**; elsewhere (00a, 03) describe `internal_remarks` just as "internal notes, never exported"
* **Drop D4 (Compare with previous term)** (decided 2026-12-21): not in the old system; the "Changed since creation" filter covers finding what was edited (see "Source filter")
   * 00a R-DE-6 → WON'T (or move to 09 Future Extensions as an idea); remove D4 and screen S4 from 13; check 18 ("What changed this term?" → Compare), 21 (Description edit row "Compare with previous term"), 03 (`cloned_from_id` "→ Compare with previous term"; `cloned_from` itself stays for the Source filter)

## 14-review-and-publish.md

* **Handbook status: not determined, preferred not to have** (see "Published → Handbook"). Say so in one line at the top; R4 Publish, R5 Unpublish, R6 Publish the whole term, screen S3 and the "Handbook status" row of the flag table are most likely **not implemented**; the points to consider if it ever comes go into the ⚑ requirement in 00a
* **Rename the page "Review & publish" → "Review & release"** (handbook publishing is gone; what remains is the description status / Freigabe); update links and 10's step list
* **Remove R3** (Edit a published description): it only pointed to 13 D3, which is merged into a plain Save without dialog; "status stays, change is live" holds for every save
* R1: drop the "if in a published handbook …" confirmation; R2 dialog: drop "12 are used in published handbooks and appear there now"
* Status table: drop "(published handbooks only)" in the public pages column
* Release right box: keep (00c is its source)
* Remove the line "Confirmed: people care about `checked` and `published`; `created` is work in progress"
* **Decided (2026-12-21): three handbook PDFs, one per status threshold** (replaces "draft = `checked` + `published`, `created` only as a 'not checked yet' line")

| PDF | Contains | Look |
|---|---|---|
| **All** | `created` + `checked` + `published` (every description) | watermark "Entwurf / Draft", status mark per module, empty sections shown |
| **Checked** | `checked` + `published` | watermark "Entwurf / Draft", status mark per module, empty sections shown |
| **Official** | `published` only | the special one: no watermark, no status marks, empty sections left out; the PDF that is issued (staff: a separate published‑only PDF exists) |

   * Simpler than the "not checked yet" line: each status level is just a filter
   * Update: 00a R-RP-9 and R-EX-2 (two PDFs → three), 14 status table (columns All / Checked / Official), 17 E1 / E2 (+ new entry for "All"), export menu counts ("All · 40", "Checked · 34 of 40", "Official · 25 of 40"), 21 export rows, 01 Exporter row, E5 source download (filter choice: all / checked / official)

## 15-descriptions-list.md

* L3: see "Source filter" (split into Source + Changed since creation)
* **Add a flow for "New description"** (R-DE-10, MUST; mentioned in 00c and 21, missing here): list → New description → module + term → Empty / Copy from <earlier term> (copy keeps the source's status) → opens the edit page; in no handbook until added
* L6: link "Review & Publish R2" → "Review & release R2"
* **CSV export** (decided 2026-12-21): keep it for both the Dean and the lecturer view (same feature, no harm); 00a R-DE-13 MUST → **SHOULD**, source "old" → "new" (the old system had no CSV; only Abfragen's Excel export of SQL results)
* **No bulk delete** (decided 2026-12-21): delete one description at a time (row ⋯ → Delete, only when in no handbook). Remove "select → Delete (bulk)" from L7, the bulk Delete from the bulk bar (21), and "(also in bulk)" from 00a R-DE-14

## 16-cloning.md

* **Merge C3 and C4** (decided 2026-12-21): one flow "Clone one handbook into another term", two entry points (handbooks list row ⋯ → Clone to another term; New handbook → program + term → Clone from an earlier handbook of the same program)
* C4: remove "or of another program for a new PO" (no cloning across programs, see 11)
* Decision box: drop "New handbook: `draft`" (handbook status)
* **`issue_date` is kept on clone** (decided 2026-12-21; was "cleared"): update the decision box ("`issue_date` cleared"), C7 ("`issue_date` is set when publishing" → the Dean updates it by hand, like the date on the title page), 04 Handbook behavior ("resets `issue_date`"), 04 notes above ("cloning still clears it"), 12 H4 ("cloned → … `issue_date` empty"), 22 Handbook fields ("cleared by cloning")
* C5 hint: "ask a MaMpf admin to create the term" (admins only do technical things)
* Status kept on copy: one short line is enough (no extra explanation)
* **C8 "Check the new term" becomes a read‑only list** (decided 2026-12-21)
   * Keep: it lists, per new handbook, entries whose module is **inactive** and entries with an **empty description** (like a filter)
   * Each row links to the entry in the handbook editor; the Dean fixes it herself with the normal flows (H10 Remove, H8 Add, H9 Move)
   * **Drop "Swap for…"** and the per-row "Remove" button: the system suggests, it does not change; code changes like ILat → MLat are done by staff
   * Update 00a R-CL-8 ("remove or swap with one click" → "lists inactive / empty entries with links"), 11 F3 (link to C8 stays), 21 handbooks list row

## 18-history.md

* Already covered: Course Source table (→ "Source filter"; migrated records keep the old Quelle), `HeadingSuggestion` row (dropped), Compare / D4 (dropped), "publish" in the Handbook row (handbook status)
* CurriculumModule row "Why: a rename changes every term that uses it" → drop the rename wording (a rename is just an edit); e.g. "subject area, active and info apply to every term"
* Lists line: use the Source filter wording (Source *new / copied*, Changed *yes / no*); imported records show their old Quelle

## 17-export.md

* **Apply the three-PDF decision** (see 14): E1 / E2 → three entries "All" (every status), "Checked" (`checked` + `published`), "Official" (`published` only); drop the "not checked yet" lines; menu counts "All · 40", "Checked · 34 of 40", "Official · 25 of 40"
* File names: `MHB_<short_name>_<term>[_draft].pdf` → three variants, e.g. `…_all.pdf`, `…_checked.pdf`, official without suffix
* E5 Source download: filter choice all / checked / official
* E2: drop "Draft handbook: as a preview … everyone else only for `published` handbooks" (handbook status); the Dean can always get the official PDF; whether it is public → 19
* E3, E4, E6, rendering engine (LaTeX): OK
* **Typst export: wanted soon, not a future extension** (corrected 2026-12-21). Add a requirement (priority to set) and remove "Rejected: Typst" from 17
   * **Scope (clarified 2026-12-21): a Typst *source file* download**, next to the `.tex` source download (E5); LaTeX stays the engine for the PDFs; storage stays LaTeX
   * The export converts the stored LaTeX (module fields, `Handbook#intro`, `Section` intro / outro) into one `.typ` file (e.g. via Pandoc LaTeX → Typst); staff compile / adjust it themselves
   * `LatexLayout` (preamble, packages) has no Typst equivalent → the `.typ` uses a fixed Typst template for page layout; hand‑made title pages / custom commands may not convert cleanly → the export lists what could not be converted, never fails silently
   * Same filter choice as E5 (all / checked / official)

## 19-public-pages.md ⚑ (open, for the next person / AI to handle)

* **The difficulty:** 19 is built on the handbook status ("published `Handbook`s", "newest **published** term", Pu1 / Pu2 / Pu7, the `/modulhandbuch/<short_name>` URL). The handbook status is not determined and preferred not to have (see "Published → Handbook"). So **nothing currently decides when a handbook is public**
* **Second difficulty:** no evidence the public pages are used. The faculty websites only link **PDFs** (stable "aktuell" file + per‑term archive); no use of the old `OUTPUT/…php` html / JSON scripts found. R-PU-5 (old links) ⚑ and question 4 to the Studiendekanat are still open. The LaTeX → HTML conversion for intros (22) is also undecided
* **Third difficulty:** copies keep their status, so after "Prepare a term" the new term's descriptions are already `published`; any rule like "public when ≥ 1 published description" shows an unfinished new term at once
* **Options (not decided):**
   * A. Old-script rule: a handbook page is public once it has ≥ 1 published description; newest such term is the default. Full 19, but shows unfinished terms right after cloning
   * B. Module pages only: each published description gets `/modulhandbuch/module/<code>[/<term>]` + JSON; no public handbook page; staff keep uploading the official PDF to the website. About half of 19, no HTML for intros
   * C. No public pages in v1: staff keep publishing PDFs; decide after the Studiendekanat answers question 4
   * Claude's lean: B, or C until question 4 is answered
* Unaffected parts if pages are built: stable URLs by `short_name` / `code`, `?embed=1`, `.json`, no `l=` / `encoding=`, drafts only with login (old `draft=1` hole closed), redirects for old links (Pu6)
* Also update when decided: 00a R-PU-1 … R-PU-7, 02 (public URL lines, already moved to the handbook-status requirement), 12 / 21 (Public link dialog), 17 E2 (who may download the official PDF)

## 20-old-handbook-system-all-screens.md (checked by Claude, 2026-12-21)

* **Correction: "codes differing only by case" is wrong**
   * `IIug_alt` / `IIuG_alt` = **one** record (#86): Kurz `IIug_alt`, Name `IIuG_alt`; sort key and printed code differ by case
   * `IBa_100_neu` does not exist: the rows are `IBa_100` (#24), `IBa_100_alt` (#25), `IBA_100_neu` (#26); inconsistent capitals, three different codes
   * Fix in 20 (Course → Code, data quality), 02 (CurriculumModule behavior "old codes differ only by case"; "Considered and rejected" row), 23 (Base data: "Codes that differ only by case")
* Add to Course → Code: `Info` is where code changes were recorded (IOPWR → IOPSC: new code + two `Info` notes, no link; ILat "ab WiSe 26/26 nicht mehr im MHB")
* Add to Modulhandbuch → ModulhandbuchListe: the 16 records with PO (from `Info`) and Expire; Mathematik BSc 100% = one record across PO 2015 → 2022; Lehramt records expired without successor
* Add to StudDekanin → ModulListe → Edit / Dozent PDF: "Prüfungsmodalitäten" is filled (IMS) but not printed (IACO PDF has no such row)
* LatexLayoutListe: drop the "(?)"; same records (settled in 00b)
* Abfragen: note that its Excel export was the only export of the old system (background for R-DE-13 → new, SHOULD)
* Optional data-quality example: `IBa_50` `Info` says "im 100% Informatik Bachelor" (copy-paste error)

## 21-screen-mapping.md

* **Many rows are out of date because of the decisions above. Update the whole file after the other docs are changed** (no separate review). Apply at least: handbook status removed, save dialog dropped, Compare (D4) dropped, Source filter split + old Quelle kept for imported records, three PDFs, no bulk delete, CSV SHOULD for Dean and lecturer, `internal_remarks` Dean only, C8 read‑only list (no Swap / Remove), C3 + C4 merged, no cloning across programs, `issue_date` manual and kept on clone, section title suggestions from an enum, `CurriculumModule#title`, Typst source download, MaMpf admins without handbook rights, namespace `ModuleHandbook::`

## 22-latex.md

* Already covered: `issue_date` (manual, kept on clone), Headings (enum in code instead of `HeadingSuggestion`), three PDFs instead of draft / official (Template table, source file names)
* **"Engine and source download"**: describe both downloads there: `.tex` source (as today) and the new **Typst `.typ` source** (converted from the stored LaTeX; fixed Typst page template; lists what could not be converted); same all / checked / official choice
* **Web pages bullet** ("the same LaTeX converted to HTML, Pandoc, MathJax / KaTeX"): no information yet on public web pages → mark ⚑ / move to 19; do not design HTML conversion now
* **Template: list the printed module fields** (from the DaCS handbook, version 15.07.2026). Header box: LV‑Nr. (`lv_number`), Name (`name`), Abbreviation / Kürzel (`printed_abbreviation`), CP / LP (`ects`), Duration / Dauer (`duration`), Offered / Angebotsturnus (`cycle`), Format (`format`), Workload / Arbeitsaufwand (`workload`), Availability / Verwendbarkeit (`usability`), Language / Sprache (`language`), Lecturer(s) / Lehrende (`lecturers`), Examination scheme / Prüfungsschema (`exam_scheme`). Rows: Learning objectives / Lernziele (`learning_goals`), Learning content / Lerninhalte (`topics`), Requirements for participation / Teilnahmevoraussetzungen (`prerequisites`), Requirements for the assignment of credits and final grade / Vergabe der LP und Modulendnote (`credit_award`), Useful literature / Nützliche Literatur (`literature`). Not printed: `exam_modalities` (⚑, see 03), `responsible_user_id`, `internal_remarks`, `status`
* **Decided (2026-12-21, final): printed "Language" row = `teaching_language` enum** on `ModuleEdition`: `de` · `en` · `de_or_en`; printed in the handbook's language ("Deutsch / German", "Englisch / English", "Deutsch oder Englisch / German or English"). Reason: DaCS prints "German or English" for the Master's Advanced Seminar (IMS: Lehrsprache "German or English"). (Briefly "free text"; replaced by this enum)
   * **Drop the `language` enum on `ModuleEdition`** (decided 2026-12-21): `teaching_language` is the only language field of a description. Content is always printed as typed
   * Its other uses switch to `teaching_language`: single-module PDF labels (`de` → German labels, `en` / `de_or_en` → English labels), the "language" filter on the descriptions list (R-DE-11), D7 hint
   * Migration: which old box to take (DE or EN fields) is an **import rule only** (the filled one; both filled → report), not a stored field. Map the old free‑text Lehrsprache ("Deutsch" → `de`, "English" / "Englisch" → `en`, "German or English" / "Deutsch oder Englisch" → `de_or_en`); anything else or empty → the language of the imported text, listed in the import report
   * Update: 03 (fields: remove `language`, add `teaching_language`; "Why one language" box), 00a R-DE-4 (→ "one text per description, as typed; printed teaching language de / en / de or en"), 13 D2 fields and D7, 15 filter, 17 E3, 22 Handbook fields / Template, 23 Module descriptions
   * A new value = a code change
   * Update 03 (fields), 22 (printed field list: Language / Sprache → `teaching_language`), 23 (Lehrsprache → `teaching_language`, no longer only a tie‑breaker), 00a R-DE-3 / R-DE-4 (R-DE-4: "one language per description" still holds for the text; the printed teaching language is separate free text)
* "Hand‑typed tables" (DaCS Table 4.1, typed in a section intro): **supported, no issue**; it is just LaTeX text in `Section#intro`, put into the `.tex` as is. Keeping its content in sync with the module pages is the staff's job. Can drop the observation from 22

## 23-migration.md

* **Module descriptions: everything around `teaching_language`** (the only language field)
   * `teaching_language` from the old Lehrsprache: Deutsch → `de`, English / Englisch → `en`, German or English / Deutsch oder Englisch → `de_or_en`; anything else or empty → report, Dean picks
   * **Content as typed**: per field, copy whichever old box (DE or EN) is filled, unchanged; no translation, no cleaning
   * Both boxes of a field filled → take the box matching `teaching_language` (`de_or_en` → EN), list it in the report
   * Replace the bullet "One language per description: take the language whose fields are filled … Lehrsprache only a tie‑breaker"
* **`issue_date`: leave empty on import**; the Dean fills it in by hand. Remove "issue_date = Semester Start"
* Course Source: keep the old Quelle as it is (see "Source filter")
* Status: still ⚑ (old storage unknown, R-MI-4)
* Replace "Codes that differ only by case (IIug_alt / IIuG_alt) …" with: **"Codes are case‑sensitive and kept exactly as typed"** (examples: code `IIuG_alt` has sort key `IIug_alt`; `IBa_100` / `IBa_100_alt` / `IBA_100_neu` use inconsistent capitals). Same wording in 02 and 20
* Red box "Resolve before importing: same module, different text": replace with "the import checks this and reports it if it occurs" (the old system already stored one text per module and term, so it most likely cannot happen)
* ⚑ **Mathematik BSc 100%**: printed handbooks show two POs (Fassung 14.07.2021 → PO 25.06.2015; Fassung 08.02.2023 → PO 05.10.2022), but the old Modulhandbuch list has **one** record "Mathematik BSc 100%" (#10, Info "neue PO vom 05.10.2022", 175 Gruppierungen) and no "alt" record. That the record holds both POs is an **inference**; an old-PO record may also have been deleted. **User to check in the old system** (are its semesters before 2022 there?). Then decide: import as 1 series (as old, reported) or split into 2

## Source filter (old "Quelle" / Course Source), decided 2026-12-21

* Old Quelle mixed two questions in one value: where a Modul came from (01 Admin, 02 Semester‑Copy, 03 erstellt durch Dozent: set at creation) and whether it was changed since (04 geändert durch Dozent: set on edit)
* **Split into two filters** on the descriptions list:
   * **Source** (set once, at creation): *new* (created by the Dean) · *copied* (cloning or "Copy from earlier term"); from `cloned_from` present / empty
   * **Changed since creation**: *yes* · *no*; from `updated_at` > `created_at` (optionally show `updated_by_id`, e.g. the lecturer)
* "Created by lecturer" no longer exists for new records (lecturers only edit; 00c)
* **Migration preserves the old Quelle as it is** (decided 2026-12-21): each imported description keeps its old Course Source value (01 Admin, 02 Semester‑Copy, 03 erstellt durch Dozent, 04 geändert durch Dozent, 05 Test) in a stored field (e.g. `legacy_source`, nullable, never changed); shown and filterable for imported records. Not derived, not mapped. Update 23 (Module descriptions) and 18 (Course Source: remove the derivation table)
* **Changed (2026-12-21): one stored column `source` for all descriptions**, replaces `legacy_source`
   * Why: the column holds the Quelle value; it is not a leftover only for old data ("legacy" sounded like one)
   * Values: new descriptions `new` / `copied` (set once at creation, by the system); imported ones the old value as it was (01 Admin … 05 Test)
   * Hidden: never typed, not on the edit form; read‑only in Details, filter / column on the list (as the old Quelle)
   * Never overwritten on edit; "Changed since creation" stays a separate filter from the timestamps
   * Name: `source` = Quelle, matches the filter label; values fixed in code (`edition_source`)
   * Updated: 00a R-DE-15 / R-MI-7, 03 (column + "Why a hidden `source` column" box), 15 L3, 18 Course Source, 21, 23; mockups + mock data
* Update: 00a R-DE-11 (filter "source") and R-DE-15 (→ the two filters above), 15 L3, 18 "Course Source" table (replace the derivation rules), 21 descriptions-list filter / column rows
* Resolves the cross-file issues "Copied unchanged" and "03/04 durch Dozent"
* Open detail: does a status-only change count as "changed"? With the timestamps, yes. If not wanted, compare only printed fields (needs a stored "last content change" time) ⚑

## Cross-file issues (from first read)

* ~~**Status on "Copy from earlier term"**: 12 H8 says `created`; 03, 16, R-CL-2 say copies keep the status~~ → **decided: every copy keeps the status**; only 12 H8 changes (see 03)
* ~~**"Copied unchanged"** / **"03/04 durch Dozent"**~~ → resolved by the Source filter split (see "Source filter")
* **"Release right"** (00a R-RP-2, 03, 14): with only one role, `dean_of_studies`, nobody can lack it. **Decided:** keep it, defined in 00c (the complete list of permissions); other docs may refer to it
* **Missing file**: `pending-thing-need-to-verify.md` is linked from ~10 docs (all ⚑ items) but is not in the project
* **Project instructions**: still point to `00a-new-handbook-overview.md` (now `00a-requirements.md`)
* **23 Migration**: Semester `Start` / `Ende` "dropped", but `Start` fills `Handbook#issue_date`; reword
* ~~**Flow ID clashes**~~ → **decided**: LaTeX layout flows `L1–L4` (11, and L2 / L3 in 12) become `LL1–LL4`; descriptions list keeps `L1–L8` (more flows, more links). `R-…` requirements vs `R1–R6` review flows: keep, the hyphen tells them apart. Update all links

## Readability (general)

* Add a glossary: old German term / UI word / model name / meaning
   * Must include **PO = Prüfungsordnung (examination regulations)**: the legal rules of a study program; a new PO → a new `HandbookSeries`, the old one gets "… alt" and an expiry date. Also spell it out at first use in each doc ("PO (Prüfungsordnung, examination regulations)")
   * Other abbreviations to spell out: LP (Leistungspunkte = ECTS credits), LV‑Nr. (Lehrveranstaltungsnummer, course number), MHB (Modulhandbuch), SWS (Semesterwochenstunden, weekly contact hours), ÜK (Übergreifende Kompetenzen, interdisciplinary competencies)
* Decide the audience for 11–19 (staff vs developers); field names get in the way for staff
* Split very wide tables (00a, 20, 21)
* Give repeated facts one home and link to it (shared edition, find-or-create, status meaning)
* Styling: `theme/handbook.css` + custom admonish types `old` / `new` / `decision` (sample in 00-overview)

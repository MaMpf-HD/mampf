# Requirements

* What the new handbook **must** do, independent of how it is designed
* Priorities:
   * **MUST**: v1 is not usable without it
   * **SHOULD**: planned for v1, can slip
   * **LATER**: not in v1; may come once it is confirmed as needed
   * **WON'T**: decided against (kept here so it is not asked again)
   * **⚑** alone: not decided yet; next to a priority: not confirmed yet
* Source:
   * *old*: the old system does it ([Old Handbook System](00b-old-handbook-overview.md))
   * *staff*: asked for by the Studiendekanat
   * *decision*: decided while designing
   * *new*: improvement over the old system
* Open points: [To Verify](pending-thing-need-to-verify.md)

## General

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-GE-1 | MUST | Runs inside MaMpf; reuses `Term`, `User` and the role system, nothing else | decision |
| R-GE-2 | MUST | One screen per thing; the role decides which actions are shown (no per‑tab copies) | new |
| R-GE-3 | MUST | UI in German and English (MaMpf convention) | decision |
| R-GE-4 | MUST | Created / last changed (who, when) on every main record; no change log | staff |
| R-GE-5 | WON'T | Raw SQL queries (old Abfragen) | decision |

## Base data

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-BD-1 | MUST | Manage study programs per PO (Prüfungsordnung, examination regulations): name, short name, default language, expire date | old |
| R-BD-2 | MUST | An expired program is not offered for new terms; its handbooks stay readable | old |
| R-BD-3 | MUST | Manage curriculum modules (code, sort key, subject area, info, internal title), term‑independent | old |
| R-BD-4 | MUST | Deactivate / reactivate a module; inactive = hidden in "Add module", existing handbooks keep it | new |
| R-BD-5 | MUST | A code stays editable after descriptions exist; changing it warns first (used in N terms, public links and old handbooks show the new code) | decision |
| R-BD-6 | MUST | No delete of a program / module that is still used; expire / deactivate instead | old |
| R-BD-7 | SHOULD | Create a module inline from the handbook editor | new |
| R-BD-8 | MUST | Reusable LaTeX layouts; each handbook picks one; one default | new |
| R-BD-9 | WON'T | Lookup tables editable in the UI (Fachgebiet, Course Cycle, Course Source) | decision |
| R-BD-10 | WON'T | "Copy a Code"; add *Duplicate* only if staff use it for program variants | decision |
| R-BD-11 | LATER ⚑ | LSF‑Sortierung and LSF fields, once confirmed still needed ([To Verify](pending-thing-need-to-verify.md) §3) | decision |
| R-BD-12 | MUST ⚑ | A study program under one PO is one handbook series; a new PO is a new series; several POs of one program can be active in the same term; each series has its own expiry (end of its PO) | old |

## Module descriptions

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-DE-1 | MUST | One description per module and term, shared by every handbook of that term | old |
| R-DE-2 | MUST | Editing a description for one term never changes another term | old |
| R-DE-3 | MUST | All old fields (LV‑Nr., ECTS as free text, 13 text fields, Kürzel, Lehrsprache), every one optional | old |
| R-DE-4 | MUST | One text per field, printed as typed (no DE + EN pairs, no translation); the printed teaching language is a separate value: German / English / German or English. Seen in real handbooks: one language each; DaCS (English) prints German modules with German text under English labels; IMS is taught "German or English" | decision |
| R-DE-5 | MUST | The edit page shows every handbook that uses the description ("Used in") | new |
| R-DE-6 | WON'T | Compare a description with the previous term (word diff) | decision |
| R-DE-7 | SHOULD | Preview as printed; single module PDF | old |
| R-DE-8 | SHOULD | Quick edit in a side panel from the handbook editor, plus a full page | new |
| R-DE-9 | MUST | Internal fields (responsible, internal remarks) are never exported | old |
| R-DE-10 | MUST | Create a description without a handbook (*New description*), empty or copied from an earlier term | old |
| R-DE-11 | MUST | Descriptions list over all terms with filters (term, program, subject area, teaching language, status, source, changed since creation, in no handbook) | old |
| R-DE-12 | SHOULD | Choose extra columns | old |
| R-DE-13 | SHOULD | CSV export of the current list | new |
| R-DE-14 | MUST | Delete a description only when it is in no handbook, one at a time | decision |
| R-DE-15 | SHOULD | Find what changed: filter Source (stored `source`: *new* / *copied*, imported: the old Quelle value) and Changed since creation (*yes* / *no*) | old |

## Handbooks

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-HB-1 | MUST | One handbook per series and term, with ordered sections and ordered modules | old |
| R-HB-2 | MUST | Sections with heading level chapter / section, optional intro / outro text, also without modules | old |
| R-HB-3 | MUST | Handbook intro as LaTeX (title page, TOC, Präambel, Studienverlaufspläne), taken over as is | old |
| R-HB-4 | MUST | Add a module by search: link the existing description, copy from an earlier term, or start empty | old |
| R-HB-5 | MUST | Reorder sections and modules by drag and drop; no typed sort keys | new |
| R-HB-6 | SHOULD | "Move to…" menu besides drag (handbooks have 40–50 entries) | new |
| R-HB-7 | SHOULD | Sections edited inline in the editor | new |
| R-HB-8 | MUST | Section numbers in the editor match the PDF; never typed | new |
| R-HB-9 | MUST | Removing a module or section never deletes a description | decision |
| R-HB-11 | ⚑ | Handbook status (`draft` / `published`): not decided, preferred not to have; nothing that depends on it is built ([Review & Release](14-review-and-publish.md)) | new |

* R-HB-11, points to consider if it is built later:
   * what makes a handbook public: the Dean clicks Publish, or (without a status) any handbook with ≥ 1 published description, as the old scripts
   * after "Prepare a term": with a status the new term stays hidden until published; without one it is visible at once, because copies keep `published`
   * the stable public URLs (`/modulhandbuch/<short_name>`, `/modulhandbuch/module/<code>`) mean "newest published term" only with a status; without one the rule is open ([Public Pages](19-public-pages.md))
   * re‑issue in the same term (new "Fassung vom"): publish again vs. live at once
   * cost: one more step per handbook (or per term)
   * fits when the system **replaces** the website upload; not needed while staff keep uploading PDFs

## Review & release

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-RP-1 | MUST | Description status `created` / `checked` / `published`, set by hand, any order | old |
| R-RP-2 | MUST | Only the Dean of Studies sets the status; `published` needs the release right | old |
| R-RP-3 | MUST | Saving never changes the status | old |
| R-RP-4 | MUST | Set the status in bulk from the descriptions list | new |
| R-RP-9 | MUST | Each status level is a PDF filter: All (every status), Checked (`checked` + `published`), Official (`published` only) | decision |
| R-RP-10 | WON'T | Enforced workflow (fixed order, reset on edit) | decision |

## Cloning

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-CL-1 | MUST | Prepare a term: copy all handbooks of all active programs in one step ("select semester, all cloned") | staff |
| R-CL-2 | MUST | A clone copies everything as it is (incl. inactive modules, status); only the term changes | decision |
| R-CL-3 | MUST | Descriptions that exist in the target term are reused, never overwritten | decision |
| R-CL-4 | MUST | A second handbook for the same series and term is blocked | decision |
| R-CL-5 | MUST | One failed program does not stop the others; retry per program | decision |
| R-CL-6 | SHOULD | Choose some programs only; choose the source term (bridge a skipped term) | new |
| R-CL-7 | SHOULD | Clone a single handbook into another term of the same series; no cloning across programs | new |
| R-CL-8 | SHOULD | "Check the new term": a read‑only list of inactive / empty entries, each linked to the editor | new |

## Export

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-EX-1 | MUST | PDF made with LaTeX, same layout as today | old |
| R-EX-2 | MUST | Three handbook PDFs: All and Checked (watermark, status marks) and Official (`published` only, no watermark) | old |
| R-EX-3 | MUST | Single module PDF, labels in the module's teaching language | old |
| R-EX-4 | MUST | Check that every module renders; name the failing module and field | old |
| R-EX-5 | MUST | A failed export never returns a half PDF; it lists the failing modules | new |
| R-EX-6 | MUST | Download the `.tex` source (compiles on its own) | old |
| R-EX-8 | WON'T | Export snapshots (reproduce an issued PDF) | decision |
| R-EX-9 | SHOULD | Download a Typst `.typ` source, converted from the stored LaTeX; lists what could not be converted | decision |

## Public pages

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-PU-1 | MUST ⚑ | If public pages are built ([Public Pages](19-public-pages.md)): published handbooks and descriptions readable without login (page, embeddable fragment, JSON) | old |
| R-PU-2 | MUST | Unreleased content is never visible without login (old `draft=1` hole closed) | new |
| R-PU-3 | MUST ⚑ | If public pages are built: stable URLs by `short_name` and `code`, not database ids | new |
| R-PU-5 | MUST ⚑ | Old script links keep working (redirects); list of external sites still needed ([To Verify](pending-thing-need-to-verify.md) §7) | old |
| R-PU-6 | WON'T | `l=` and `encoding=` parameters (one text per module, UTF‑8 only) | decision |
| R-PU-7 | SHOULD ⚑ | Look of the public pages ([To Verify](pending-thing-need-to-verify.md) §9) | – |

## Roles

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-RO-1 | MUST | One role `dean_of_studies` runs everything | decision |
| R-RO-2 | MUST | The assigned lecturer edits the text of their own descriptions while not `published` (evidence ⚑: [Roles → Changes against the old system](00c-roles-and-permissions.md#changes-against-the-old-system)) | old |
| R-RO-3 | MUST | Lecturers see only their own descriptions and which handbooks use them; no handbook screens | decision |
| R-RO-4 | WON'T | Lecturers create or delete descriptions | decision |
| R-RO-5 | WON'T | Read‑only viewer role (Prüfungsamt etc.); public pages cover it | decision |
| R-RO-6 | MUST | Only the Dean of Studies edits internal remarks; the assigned lecturer sees them read‑only | decision |
| R-RO-7 | MUST | MaMpf admins get no handbook rights; they only set the `dean_of_studies` flag and manage terms | decision |

## Migration

| ID | Prio | Requirement | Source |
|---|---|---|---|
| R-MI-1 | MUST | Import all old data (all codes, programs, terms, descriptions, handbooks, LaTeX) as it is | decision |
| R-MI-2 | MUST | An import report lists everything the Dean should check | new |
| R-MI-3 | MUST | Running the import again gives the same result | decision |
| R-MI-4 | ⚑ | Migrate the description status (old storage location unknown, [To Verify](pending-thing-need-to-verify.md) §2) | old |
| R-MI-5 | MUST | The import checks for the same module with different text in two programs of a term and reports it | decision |
| R-MI-6 | MUST | The old "Dozent (intern)" text is migrated together with "Bemerkungen" into the internal remarks | decision |
| R-MI-7 | MUST | Each imported description keeps its old Course Source (Quelle) as it is, in `source` | decision |

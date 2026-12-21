# Mock data: Modulhandbuch

For mockups only. Codes and titles come from the old system; people, LV numbers (`99…`) and module texts are fictitious.
Fields are model fields only (1:1 to old fields); anything derived lives in the mockups (`mock-data.js`) or as a documented model method.
Stored texts are LaTeX fragments, as in the old system (`Handbook#intro`, `Section#intro` / `#outro`, module text fields). `Handbook#title` / `#issue_date` are management fields; `intro` holds the opening chapters (shortened: no title page / `\tableofcontents` in the mock data). `latex_layouts.json`: two `LatexLayout`s copied from an old Header, German (default) and English; each handbook points to one via `latex_layout_id`. `Section#info` is the old Gruppierung Info (filled for Informatik BSc 100% SoSe 2026).
`created_at` / `updated_at` / `created_by_id` / `updated_by_id` on module editions, handbooks, study programs and curriculum modules (old `tst_create` / `tst_change`, `Erstellt` / `Geändert`; see [History](../../features/modulhandbuch/18-history.md)): cloned handbooks are created by user 1, imported records by user 2; `updated_by_id` is empty while unchanged. Sections and entries have timestamps only.
Exception: the DaCS handbooks 8 and 9 mirror the real *MHB Informatik MSc DaCS* (version 15.07.2026): outline, intro texts, module list, CP, cycle, format and workload as printed, texts shortened; people and LV numbers still fictitious.

| File | Model | Count |
|---|---|---|
| `enums.json` | `subject_area`, `language` (handbook), `teaching_language` (edition: de / en / de_or_en), `edition_status`, `heading_level`, `edition_source` (values of `ModuleEdition#source`: new / copied / the five old Quelle values), `section_title` (title suggestions, enum in code) | – |
| `terms.json` | `Term` (reused) | 5: SoSe 2025 … SoSe 2027 (SoSe 2027 exists, no handbooks yet: target for "Prepare a term") |
| `users.json` | `User` | 7: 2 with role `dean_of_studies`, 4 lecturers (no role, assigned to descriptions), 1 student (no role, no assignment) |
| `handbook_series.json` | `ModuleHandbook::HandbookSeries` (one program + one PO) | 5, two expired (Informatik BSc 100% alt 2026-01-01, Informatik BSc alt PO 3.7.2012 2024-01-01; the latter has no handbooks) |
| `curriculum_modules.json` | `ModuleHandbook::CurriculumModule` | 57 |
| `module_editions.json` | `ModuleHandbook::ModuleEdition` | 97 |
| `handbooks.json` | `ModuleHandbook::Handbook` (old Modulhandbuch + Semester, Latex Elemente) | 11 |
| `latex_layouts.json` | `ModuleHandbook::LatexLayout` (old Latex Element Header) | 2 |
| `sections.json` | `ModuleHandbook::Section` (old Gruppierung) | 53 |
| `section_entries.json` | `ModuleHandbook::SectionEntry` (old Zusammenstellung) | 103 |

| `permissions.json` | Rights per screen (not a model; mockups only) | 12 screens |

Old lookups without a file: Course Cycle (dropped, `cycle` is free text), Course Source (→ `ModuleEdition#source`: `new` / `copied`; imported records keep the old value). "Changed since creation" is derived from the timestamps.
No handbook status (⚑ R-HB-11): `handbooks.json` has no `status` / `published_at`; `issue_date` is set by hand and kept when cloned.

## Permissions

`permissions.json` is the data version of [Screen mapping](../../features/modulhandbuch/21-screen-mapping.md) and [Roles & Permissions](../../features/modulhandbuch/00c-roles-and-permissions.md). One entry per screen, one line per role:

```json
{ "role": "lecturer", "scope": "own", "allowed_actions": "all", "edit_when": "not_published",
  "denied_actions": ["set_status", "change_responsible"] }
```

- A role not listed has no access to the screen (no menu entry, URL → not allowed / login). Links to such screens are hidden too (e.g. lecturer: "Used in" without links to the handbook editor).
- `scope`: which records the role sees. The difference between roles is mostly here, not in the actions.
- `denied_actions`: the few actions the role does not get although it sees the screen.
- `edit_when`: when the role may change a record it sees (otherwise read‑only).
- `flag`: the screen's rights are an assumption (⚑).

| `role` | Who | How it is decided |
|---|---|---|
| `dean` | Dean of Studies | user has role `dean_of_studies` |
| `lecturer` | assigned lecturer | logged in, `responsible_user_id` on at least one description (not a role) |
| `other` | any other logged-in user | logged in, no role, no assignment |
| `public` | not logged in | – |

| Value | Meaning |
|---|---|
| `scope: "own"` | descriptions with `responsible_user_id == current_user.id` |
| `scope: "published"` | `published` descriptions only (public pages ⚑; there is no handbook status) |
| `edit_when: "not_published"` | the description is not `published` (⚑ assumption) |

## Scenarios covered

| Case | Records |
|---|---|
| Clone chain over 4 terms, last one just cloned (status kept from the source, not edited) | IAD editions 1 → 2 → 3 → 4 |
| Clone chain, `cycle` says winter but listed every term (as in the old system) | IACO 5 → 23 → 6, MA4 21 → 10 → 22 → 11 |
| Just cloned, untouched (status as its source, Source `copied`, Changed `no`) | IAD 4, IRL 24 |
| Module leaves the handbook (`active: false`) | IAML, MD1, IFML |
| New module in SoSe 2026 | IARCA, IRL |
| Teaching language change between terms (de → en) | MA4 10 → 11 |
| Teaching language `de_or_en` | IMS 25, 61 |
| Internal `title` set (else the newest description's name is shown) | IAD, MA4, IMS, ILat, MLat |
| Imported, `source` = old Quelle | terms SoSe 2025 – SoSe 2026: mostly `01 Admin` / `04 geändert durch Dozent`, `02 Semester-Copy`; MLC1 18 `03 erstellt durch Dozent`, MFIN 19 `05 Test` |
| Created in MaMpf (`source` `new` / `copied`) | all WS 2026/27 editions |
| Rename via new code, text copied | ILat 15 → MLat 16 |
| No lecturer assigned yet | IITS3 17, SCMT 20 |
| Module never used ("not used yet") | IPK, IFML, MA1, MB1, ME9, SCFA, MG10 |
| Placeholder code without info and without descriptions | MG10 |
| Each status | `created`, `checked`, `published` |
| Each subject area | math, cs, general |

## Handbooks

| id | Program | Term | Issue date | Cloned from | Entries (edition ids) |
|---|---|---|---|---|---|
| 1 | Informatik BSc 100% | SoSe 2025 | 2025-04-01 | – | IAD 1, MA4 21 |
| 2 | Informatik BSc 100% | WS 2025/26 | 2025-10-01 | 1 | IAD 2, MA4 10, MD1 9 |
| 3 | Informatik BSc 100% | SoSe 2026 | 2026-04-01 | 2 | IAD 3, MA4 22, ILat 15 |
| 4 | Informatik BSc 100% | WS 2026/27 | 2026-04-01 (kept from 3) | 3 | IAD 4, MA4 11, MLat 16 |
| 5 | Informatik BSc 100% alt | WS 2025/26 | 2025-10-01 | – | IAD 2, MA4 10, MD1 9 |
| 6 | Informatik MSc DaCS | SoSe 2025 | 2025-04-01 | – | IAML 7 |
| 7 | Informatik MSc DaCS | WS 2025/26 | 2025-10-01 | 6 | IAML 8, IACO 5 |
| 8 | Informatik MSc DaCS | SoSe 2026 | 2026-04-01 | 7 | 40 entries, see [DaCS mirror](#dacs-mirror) (incl. IACO 23, IARCA 12, IRL 14, ILat 15) |
| 9 | Informatik MSc DaCS | WS 2026/27 | 2026-04-01 (kept from 8) | 8 | 42 entries, see [DaCS mirror](#dacs-mirror) (incl. IACO 6, IARCA 13, IRL 24, IITS3 17, MLat 16) |
| 10 | Mathematik BSc 100% | WS 2025/26 | 2025-10-01 | – | MA4 10, MD1 9 |
| 11 | Mathematik BSc 100% | WS 2026/27 | 2025-10-01 (kept from 10) | 10 | MA4 11, MLat 16 |

Sections are the same per program (positions 1…n); a cloned handbook's sections point to the source sections via `cloned_from_id`.

Editions follow the clone flow: cloning a handbook find‑or‑creates an edition in the target term for **every** module it lists, inactive ones too (`cloned_from_id` = source edition); everything is copied as is, `status` and `internal_remarks` included. Modules added afterwards get a new edition (empty, or copied from an earlier term).

| Case | Records |
|---|---|
| Clone chain, handbook ↔ edition lineage match | Handbooks 1 → 2 → 3 → 4 with IAD 1 → 2 → 3 → 4, MA4 21 → 10 → 22 → 11; DaCS 6 → 7 → 8 → 9 |
| Clone bridging a skipped term (WS → WS) | Handbook 10 → 11 |
| Clone reuses an existing edition | MA4 11 in 11 (created by cloning handbook 4) |
| Inactive module after cloning, handled by "Check the new term" (C8) | ILat swapped for MLat in 4; IAML removed from 9; MD1 removed from 3 / 11 |
| Module added after cloning | MD1 9 in 2, ILat 15 in 3, IARCA 12 + IRL 14 in 8, IITS3 17 in 9, MLat 16 in 4 / 11 (copied from ILat) |
| Handbook built without clone (first term in the mock data) | 1, 5, 6, 10 |
| Just cloned: `issue_date` still the source's (set by hand before issuing) | 4, 9, 11 |
| One edition in several handbooks | IAD 2 (2, 5), MA4 10 (2, 5, 10), MD1 9 (2, 5, 10), MA4 11 (4, 11), MLat 16 (4, 11) |
| Handbook with an unreleased edition (missing from the Official PDF) | IRL 14 (`checked`) in 8 |
| Teaching language ≠ handbook language | MA4 11 (en) in Mathematik BSc 100% (de) |
| Expired program: handbooks only up to its expiry, not cloned on | Informatik BSc 100% alt: only 5 |
| Chapter heading without entries (old: chapter inside a Gruppierung intro) | Section "Wahlbereich" in Informatik BSc 100% |
| Empty section with intro + outro | "Anwendungsgebiet", "Master's Thesis" |
| `chapter` and `section` heading levels | "Wahlmodule Informatik" is `section` |
| Edition in no handbook (deletable) | MLC1 18, MFIN 19, SCMT 20 |
| English handbook | DaCS (6–9) |
| New outline in a cloned handbook (sections not cloned from the source) | DaCS 8 (outline differs from 7) |
| Chapter holding modules directly | DaCS "Compulsory modules", "Interdisciplinary competencies" |
| Chapter with sections below, text‑only sections, `###` heading in an intro | DaCS "Elective modules" → 4.1, 4.3 (4.3.1 / 4.3.2), 4.4, 4.5 |
| Numbering after intro chapters (intro has two `#` chapters → first section is 3) | DaCS 8, 9 |
| German editions in an English handbook | IITS2, IITS3, IPBB in DaCS 8 / 9 |
| No CP (`ects` empty) | IASE, IARCA, IAuPl, ICV, IGNNS, IMBTSA, IMoCh, INLPT, IRL, ISWEco |
| `ects` as free text (old Leistungspunkte) | MLat (`3 ÜK`), IInd / IBil (`1 ÜK pro 30 h`), IAus (`4 ÜK für 3 Zeitmonate`) |
| LV-Nr. on two lines / placeholder | IASE (`L …` / `E …`), IITS2 (`V …` / `Ü …`), IMS (`990024XXXX`) |
| `abbreviation` (old Kürzel) ≠ code; all others hold the code | IITS2 (`IITS2, ITSec2`), IITS3 (`IITS3, ITSec3`) |
| Lecturer not a MaMpf user (no `responsible_user_id`) | most DaCS editions |

## DaCS mirror

Outline of handbooks 8 and 9 (as printed; chapters 1–2 come from `Handbook#intro`):

| No. | Level | Title | Modules |
|---|---|---|---|
| 3 | chapter | Compulsory modules | IMS, IMP, IAF, IMT, IMC |
| 4 | chapter | Elective modules | – |
| 4.1 | section | Module assignment to subject areas | – (table in intro) |
| 4.2 | section | Modules from computer science | 33 in WS 2026/27, alphabetical; SoSe 2026 without IITS3, IRMI (new in WS) |
| 4.3 | section | Modules from BSc/MSc Mathematics | – (4.3.1, 4.3.2 as `###` in intro) |
| 4.4 | section | Modules from MSc Physics | – |
| 4.5 | section | Modules from the MSc Computer Engineering | – |
| 5 | chapter | Interdisciplinary competencies | MLat (SoSe 2026: ILat), IInd, IBil, IAus |

WS 2026/27 editions are clones of the SoSe 2026 ones with the source's status (mostly `published`, untouched), except the ones edited after cloning (status set again by the Dean, e.g. `checked` IMS, IMP, IAE, IDS2, IMLE; `created` ICV, IPM) and new ones without source: IRMI, IITS3, MLat (swapped in for ILat).

Generated once by a script from the printed handbook; edit the JSON by hand from now on.

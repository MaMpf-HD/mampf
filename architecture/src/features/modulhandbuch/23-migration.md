# Migration

* How the old data becomes the new records
* Old structure: [Old Handbook System](00b-old-handbook-overview.md)
* Result for the Dean: the [Import report](../../mockups/modulhandbuch/import-report.html)

* **Principle: take the data over as it is**
   * nothing cut, parsed or translated
   * the import only reports what the Dean should look at

* The import keeps a mapping old id → new id (Code → `CurriculumModule`, Modulhandbuch → `HandbookSeries`, Modulhandbuch + Semester → `Handbook`, Gruppierung → `Section`, Modul → `ModuleEdition`). The mapping is part of the import, not of the models.
* Running it again gives the same result (records are found by their old id or exact content before one is created). One transaction per handbook.
* Older terms are imported for reference; checks run on the newest term of each program.
* Every report line is listed in the import report, so the Dean checks each handbook once.

```admonish warning "Resolve before importing: same module, different text"
* Legacy data may contain the same Code with **different** text in two programs of one term
* The new model allows one `ModuleEdition` per (`CurriculumModule`, `Term`)
* Resolve each case first:
   * choose one text, or
   * split into two curriculum modules if genuinely different (e.g. different ECTS for another faculty)
```

---

## Base data

| Old | New |
|---|---|
| Code `Name` (printed form, e.g. `MB1`) | `CurriculumModule#code` |
| Code `Kurz` (`MB01`; sets the list order) | `sort_key`, as is |
| Code `Fachgebiet` | `subject_area`; empty (`select ...`: ITA, SCAP, SCASP, SCMa, SCS, TEST) stays empty |
| Code `Info` | `info`, as is |
| Modulhandbuch `Name`, `Kurz`, `Default Sprache`, `Info` | `HandbookSeries` `name`, `short_name`, `default_language`, `info` |
| Modulhandbuch `Expire Date` | `expires_on`; `2099-01-01` → empty |
| Semester | MaMpf `Term`, matched by season + year (`2026/27 WiSe` → `WS 2026`); `Start` / `Ende` dropped |

* **Every Code is imported**, incl. ~70 empty placeholders (MG*, MH*, …) and `TEST` ("bitte nicht löschen"). Without a description in the newest term they come in inactive.
* `active` = has a Modul in the newest semester with modules; flagged when `Info` says otherwise ("nicht mehr im MHB").
* Codes that differ only by case (`IIug_alt` / `IIuG_alt`), contain spaces (`MA6 IPR`) or umlauts (`ISWÖk`) are kept as they are (see [Base Data](02-base-data.md#handbookcurriculummodule-activerecord-model)).

```admonish note "Decided: lookup values move from the UI into code"
* Old: staff edited lookup tables in the UI
* New:
   * `subject_area`: enum (3 values, DE / EN labels from the old Fachgebiet table) → a new value needs a developer
   * `cycle`: free text
   * source: derived
* **To do: tell the staff** ([To Verify](pending-thing-need-to-verify.md) §3)
```

## Module descriptions

* **One language per description**: take the language whose fields are filled. Both filled → take the one matching `Lehrsprache` (free text, only a tie‑breaker) and report it.
* `name` from Modulbezeichnung, `lv_number` from LV‑Nr. (as text, line breaks kept), all text fields from the chosen language.
* `ects` from Leistungspunkte, as typed; values without a leading number are reported (no fix needed).
* `abbreviation` from `Kürzel`, as typed; the placeholder "info-kürzel" becomes empty.
* `responsible_user_id` is **new**: match the email in `Dozent (intern)` ("Dr. X (x@iwr.uni-heidelberg.de)") against MaMpf users; no match → empty and reported, the Dean assigns it. The text itself goes to `internal_remarks` together with `Bemerkungen`.
* `status` from the old status field, once found (see [To Verify](pending-thing-need-to-verify.md) §2).
* Modul records with Course Source "05 Test" are imported like any other and reported ("old source 05 Test"), so the Dean can delete them.

## Handbooks, sections, entries

| Old | New |
|---|---|
| (Modulhandbuch, Semester) | `Handbook`; `title` = Modulhandbuch `Name`; `issue_date` = Semester `Start` (the date on the old title page stays in `intro`, not read) |
| Gruppierung `Name DE` (or EN) | `Section#title` |
| Gruppierung `Überschrift in Tex als` | `Section#heading_level` |
| Gruppierung `Kurz DE` number prefix | order → `Section#position` (numbers not kept, not printed) |
| Gruppierung `Info` | `Section#info` |
| Gruppierung `Vorsemester Gruppierung` | `Section#cloned_from_id` |
| Zusammenstellung position (1, 2, 5, 6, 8, …) | order → `SectionEntry#position` |

## LaTeX

* New design: [LaTeX: Old → New](22-latex.md)

| Old | New |
|---|---|
| Latex Element **Header** | `LatexLayout`, copied as is; identical sources share one layout |
| Latex Element **Intro** | `Handbook#intro`, unchanged |
| Latex Element **Footer** | dropped (template); anything other than `\end{document}` → report |
| Latex Element **Info** | dropped (kept in the report for reference) |
| Gruppierung **Latex Intro** / **Latex Extro** | `Section#intro` / `#outro`, unchanged; a `\chapter` / `\section` in an Extro → report |

```
# 1. Header → LatexLayout
for each old (Modulhandbuch, Semester), newest term first:
    layout = LatexLayout with exactly this Header source, or create one
             (name "<Modulhandbuch Kurz> <Semester Kurz>" of its first use)
    handbook.latex_layout_id = layout
default = the layout used by most handbooks of the newest term
report: number of layouts, and which handbooks share each one

# 2. Per old (Modulhandbuch, Semester)
handbook.intro = Intro Latex Source
if Footer is not "\end{document}": report "footer has content"
for each Gruppierung → Section:
    section.intro, section.outro, section.info = Latex Intro, Latex Extro, Info
    if Latex Extro contains \chapter or \section: report "heading in Extro"

# 3. Checks (newest term only)
report every \ref / \pageref without a matching \label in this handbook
report typed section numbers in text ("Section 2.3", "Kapitel 4")
compare the editor numbering with the PDF (\chapter* or own commands in intro)
run Check render once; report errors
```

* Grouping near‑duplicate layouts (e.g. differing only in a comment) is not part of the import; staff can merge them later. Only the Header of Informatik BSc 100% is in the screenshots so far.

**Example: Informatik BSc 100%, SoSe 2026**

| Old | Becomes |
|---|---|
| Header [788] | `LatexLayout` "Informatik BSc 100 2026 SoSe" (or an existing one with the same source) |
| Intro | `Handbook#intro` (title page, Präambel, TOC, Studienverlaufspläne, `\chapter{Pflichtbereich}`) |
| Gruppierung *01 Pflichtmodule Informatik* | `intro` = "Nachfolgend sind …" (its `\pageref{Studverlplanoption1}` still finds the label in the intro), `outro` = `\newpage` |
| Extro of *02 Pflichtmodule Mathematik* with `\chapter{Wahlbereich}` | `Section#outro`, unchanged; report "heading in Extro". Prints correctly while *02* stays in place; the Dean can move it into its own `Section` (chapter, no entries) |
| Footer | nothing |

## History

| Old | New |
|---|---|
| `tst_create` / `tst_change` of Code, Modulhandbuch | `created_at/by`, `updated_at/by` of `CurriculumModule`, `HandbookSeries` |
| `tst_create` / `tst_change` of Gruppierung | times only, on `Section` |
| `Erstellt` / `Geändert` of Modul | `created_at/by`, `updated_at/by` of `ModuleEdition` |
| — | `Handbook#created_at` = earliest `tst_create` of its Gruppierungen and Latex Elemente; `*_by` empty |
| `History` field | not migrated |

* User names (`[Nachname, Vorname]`) are matched to MaMpf users; no match → empty. `[X]` (no user, e.g. after the semester copy) → empty.
* `2001-01-01 00:00:00` in `tst_change` / `Geändert` means "never changed" → `updated_at = created_at`.

## Not migrated

| Old | Why |
|---|---|
| Second language of every field (DE/EN pairs), LV‑Nr. (EN), Leistungspunkte (EN) | One language per `ModuleEdition` |
| Gruppierung `Name EN` / `Kurz EN` | One `title` in the handbook's language |
| Fachgebiet, Kürzel / Code on Modul | Come from `CurriculumModule` |
| Course Cycle table (other, SS, WS, WS/SS) | Not used by the Modul form; `cycle` comes from free‑text Turnus |
| Course Source table (01 Admin … 05 Test) | Derived ([History → Course Source](18-history.md#course-source)) |
| `prerequisites`, `sugknowledge`, `objective` (JSON) | Obsolete since WS 2015/16 |
| `sws_vorlesung`, `sws_uebung`, `leistungspunkte_lsf`, `typ_veranstaltung_lsf`, `lsfsort`, LSF‑Sortierung | **Do not implement** until answered whether still needed (LSF replaced by heiCO since SoSe 2024; [To Verify](pending-thing-need-to-verify.md) §3) |
| Latex Layout list, Latex Element `Info`, Git Export | Same records / visible in the editor / database backups |
| Abfragen | Framework feature, stored query list empty; filters + CSV instead |
| `History` field | Only the final version per term counts ([History](18-history.md)) |

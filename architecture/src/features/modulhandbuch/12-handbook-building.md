# Flows & Screens: Handbook Building

* Create a `Handbook`, edit its intro, sections and module list

```admonish old "Old system"
* A handbook = (Modulhandbuch, Semester), built in the Modulhandbuch tab
* Sections = **Gruppierung** (`Name DE/EN`, `Überschrift in Tex als`, `Latex Intro` / `Latex Extro`); entries = **Zusammenstellung**
* Intro = Latex Element **Intro**; layout = Latex Element **Header**
* Details: [Old Handbook System](00b-old-handbook-overview.md), [Migration](23-migration.md#handbooks-sections-entries)
```

## Flows

### Handbook

**H1. Create a handbook (empty)**
* Where: Handbooks list → **New handbook** → program (active only) + term → **Start empty**
* Result: language from the program, title "Modulhandbuch \<program>", intro from the template (H4), one section from the first title suggestion ("Pflichtmodule" / "Compulsory modules", in the handbook's language); the editor opens
   * Why that section: real handbooks open with the compulsory modules after the intro chapters (e.g. Informatik MSc DaCS: 1–2 intro, 3 Compulsory, 4 Elective, 5 Interdisciplinary)
* If a handbook for that pair exists: shown before submit, with a link

**H2. Create a handbook by cloning**
* New handbook → **Clone from** \<earlier term of the same program>, or Prepare a term ([Cloning](16-cloning.md))

```admonish decision "Same series only"
Cloning stays within one series (program + PO); never across programs ([Cloning](16-cloning.md))
```

**H3. Delete a handbook**
* Where: Handbooks list → ⋯ → **Delete**; asks "Deletes 5 sections and 39 entries. Module descriptions stay."

```admonish decision "Always allowed, after this confirmation"
There is no handbook status, so nothing blocks a delete ([Future Extensions → Handbook status](09-future-extensions.md#handbook-status-draft--published))
```

### Intro

**H4. Edit the intro**
* Where: editor → **Intro** block above the first section → ✎ → LaTeX source
* See it rendered: **Check render** / **PDF ▾ All** (H12); no separate preview
* Content: `intro` LaTeX as in the old Latex Element Intro (title page with its date, `\tableofcontents`, Präambel, Studienverlaufspläne, opening chapters)
* Not part of it: `title`, `issue_date`, language (fields in the editor header, edited like any other field)
* Start value: cloned → from the source (`issue_date` too); empty new → template's title page + `\tableofcontents`

### LaTeX layout

**LL3. Pick a layout**
* Where: editor header → `Layout [Standard ▾]` (next to Language), with an **edit** link to master data
* After a change: "Run Check render to see the result."

**LL4. New handbook / cloning**
* New handbook: the default layout; clone: the source's layout

### Sections

**H5. Add a section**
* Where: editor → **+ Section** (at the end, or "insert below" on a section)
* Fields: `title`, `heading_level` (chapter / section), optional `intro`, `outro`
* Without modules: allowed (text only); a chapter is usually a heading for the sections below it ("Wahlbereich")

```admonish decision "Section title: suggestions, free text saved"
* The field offers suggested texts from an enum in code, in the handbook's language; picking one fills the title, typing is still possible
* Only the text is saved: no `kind` column ([Future Extensions → Section grouping by kind](09-future-extensions.md#section-grouping-by-kind))
```

**H6. Edit / reorder a section**
* Click the title → edit inline (S4); drag the handle to reorder

**H7. Delete a section**
* Empty → deleted directly
* With entries → "Removes 14 entries from this handbook. The descriptions stay." → confirm

### Entries

**H8. Add a module**
* Where: in a section → **+ Add module** → search code or title (active modules; inactive via "show inactive")
* Each result shows its state in the handbook's term:

| State in the handbook's term | Shown | Action |
|------------------------------|-------|--------|
| `ModuleEdition` exists | "exists · used in BSc 50%" | **Add** → entry links it |
| Missing, earlier term has one | "last: SoSe 2026" | **Copy from SoSe 2026** (keeps the source's status) / **Empty** (starts `created`) → created, then the entry |
| Missing, never had one | "new" | **Add empty** |
| Already in this handbook | "in Wahlmodule Informatik" | disabled |
| No such module | — | **Create module "XYZ"** ([Base Data](11-base-data.md) F1b) |
| Code exists, module inactive (not shown) | "MD1 exists but is inactive" | none; tick "show inactive" or reactivate it ([Base Data](11-base-data.md) F3); codes stay unique |

* Result: entry at the end of the section, highlighted

```admonish decision "Copy keeps the status"
**Copy from \<earlier term>** keeps the source's status (as cloning does); **Empty** starts `created`
```

**H9. Reorder / move a module**
* Drag within or across sections, or row ⋯ → **Move to…** (for long handbooks)
* With a status filter on: drag is off (hint next to the filter), **Move to…** still works
   * why: the filter hides entries, so a drop position among the hidden ones is unclear; reorder on the full list

**H10. Remove a module**
* Row ⋯ → **Remove** → "Removes IAD from BSc 100% only. BSc 50% keeps it."
   * or: "IAD WS 2026/27 is then in no handbook; it stays in the descriptions list."

**H11. Open a description**
* Row click → side panel ([Description Editing](13-description-editing.md) S2)

### Check

**H12. Check before export**
* Toolbar → **Check render**, **PDF ▾** (All / Checked / Official) ([Export](17-export.md))

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Handbooks list**: [mockup](../../mockups/modulhandbuch/handbooks-list.html)
   * Row click → S2; ⋯ menu: Open, Clone to another term, PDF (All / Checked / Official), Delete
   * Default term: newest term with handbooks
* **S2. Handbook editor**: [mockup](../../mockups/modulhandbuch/handbook-editor.html)
   * Intro block: the chapters in `intro` as a one-line outline; section numbers continue from them ([LaTeX → Numbering](22-latex.md#numbering-in-the-editor))
   * ⠿ drag handle · ○ created ◐ checked ● published · 🔗N = used in N handbooks
   * Collapse / expand all sections
* **S3. Add module dialog**, **S4. Section edit (inline)**, **S5. Intro**: in the [editor mockup](../../mockups/modulhandbuch/handbook-editor.html)

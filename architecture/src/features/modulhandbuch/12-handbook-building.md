# Flows & Screens: Handbook Building

Create a `Handbook`, edit its intro, sections and module list.

---

## Flows

### Handbook

**H1. Create a handbook (empty)**
1. Handbooks list → **New handbook**.
2. Pick program (active only) and term. A handbook for that pair exists → shown before submit, with a link.
3. **Start empty** → `Handbook` in `draft`, language from the program, title "Modulhandbuch <program>"; the editor opens.

**H2. Create a handbook by cloning**
- New handbook → **Clone from** <earlier term>, or Prepare a term. See [Cloning](16-cloning.md).

**H3. Delete a handbook**
- Handbooks list → ⋯ → **Delete**. Only `draft`. Asks: "Deletes 5 sections and 39 entries. Module descriptions stay."
- `published` → disabled: "Unpublish first."

### Intro

**H4. Edit the intro**
1. Editor → **Intro** block above the first section → ✎.
2. Edit `intro` (LaTeX, as in the old Latex Element Intro): title page with its date, `\tableofcontents`, Präambel, Studienverlaufspläne, opening chapters.
3. **Preview** shows it as printed. Save.
- `title` and `issue_date` are management fields in the editor header, not part of the intro.
- Cloned handbook: `intro` and `title` come from the source; `issue_date` is empty.
- Empty new handbook: `intro` starts with the template's default title page and `\tableofcontents`.

### LaTeX layout

**L2. Pick a layout**
1. Editor header → `Layout [Standard ▾]` (next to Language), with an **edit** link to the layout (master data).
2. After a change: "Run Check render to see the result."

**L3. New handbook / cloning**
- New handbook: the default layout. Clone: the source's layout.

### Sections

**H5. Add a section**
1. Editor → **+ Section** (at the end, or "insert below" on a section).
2. Enter `title`, `heading_level` (chapter / section), optional `intro`, `outro`. A section may stay without modules (text only).
- A chapter usually has no modules: it is a heading for the sections below it ("Wahlbereich").

**H6. Edit / reorder a section**
- Click the section title → edit inline (title, heading level, intro, outro).
- Drag the section handle to reorder.

**H7. Delete a section**
- Empty → deleted directly.
- With entries → "Removes 14 entries from this handbook. The descriptions stay." → confirm.

### Entries

**H8. Add a module**
1. In a section → **+ Add module** → search code or title (active `CurriculumModule`s).
2. Each result shows its state in the handbook's term:

| State in the handbook's term | Shown | Action |
|------------------------------|-------|--------|
| `ModuleEdition` exists | "exists · used in BSc 50%" | **Add** → entry links it |
| Missing, earlier term has one | "last: SoSe 2026" | **Copy from SoSe 2026** / **Empty** → created (status `created`), then the entry |
| Missing, never had one | "new" | **Add empty** |
| Already in this handbook | "in Wahlmodule Informatik" | disabled |
| No such module | — | **Create module "XYZ"** (see [Base Data](11-base-data.md) F1b) |

3. The entry appears at the end of the section, highlighted.

**H9. Reorder / move a module**
- Drag within a section, or to another section.
- Or row menu ⋯ → **Move to…** (section list), for long handbooks.

**H10. Remove a module**
- Row ⋯ → **Remove** → "Removes IAD from BSc 100% only. BSc 50% keeps it." (or: "IAD WS 2026/27 is then in no handbook; it stays in the descriptions list.")

**H11. Open a description**
- Click the row → side panel with the description (see [Description Editing](13-description-editing.md)).

### Check

**H12. Check before export**
- Toolbar → **Check all modules render** → result list (see [Export](17-export.md)).
- Toolbar → **Draft PDF**.

---

## Screens

### S1. Handbooks list

```
Handbooks                                   [Prepare a term…]  [+ New handbook]

Program [All ▾]  Term [WS 2026/27 ▾]  Status [All ▾]   [✓] Hide expired programs

Program                     Term        Status     Modules  created/checked/published
Informatik BSc 100%         WS 2026/27  draft      39       12 / 3 / 24        ⋯
Informatik BSc 50%          WS 2026/27  draft      21        4 / 0 / 17        ⋯
Mathematik BSc 100%         WS 2026/27  published  52        0 / 0 / 52        ⋯
…
```

- Row click → S2. ⋯ menu: Open, Clone to another term, Draft PDF, Official PDF, Delete.
- Default term: newest term with handbooks.

### S2. Handbook editor

```
Informatik BSc 100% · WS 2026/27 · draft                [Check render] [Draft PDF ▾] [Publish]
Title [Modulhandbuch Informatik BSc 100%]  Issue date [__.__.____]
Language [de ▾]  Layout [Standard ▾] edit
39 modules: 12 created · 3 checked · 24 published

▸ Intro  title page · contents · Präambel · 1 Studienverlaufspläne     ✎ Preview

▾ 2  Pflichtbereich                         (chapter)                    ✎ ⋯
▾ 2.1 Pflichtmodule Informatik              (section)                    ✎ ⋯
     "Nachfolgend sind die Pflichtmodule …"
     ⠿ IPI   Einführung in die Praktische Informatik  de  ● published  🔗3   PDF ⋯
     ⠿ IPK   Programmierkurs                          de  ○ created    🔗2   PDF ⋯
     ⠿ IAD   Algorithmen und Datenstrukturen          de  ◐ checked    🔗3   PDF ⋯
     [+ Add module]
▾ 2.2 Pflichtmodule Mathematik              (section)                    ✎ ⋯
     …
[+ Section]
```

- Intro block: the chapters found in `intro` are listed as a one-line outline; numbers continue from them (here: one `\chapter` in the intro, so the first section is 2; see [LaTeX → Numbering](22-latex.md#numbering-in-the-editor)).
- ⠿ = drag handle. Status: ○ created, ◐ checked, ● published. 🔗N = used in N handbooks.
- ✎ = edit section inline (S4). Row click → description side panel.
- Collapse / expand all sections for long handbooks.

### S3. Add module dialog

```
Add module to "Wahlmodule Informatik"
Search [itS_____________]

IITS1  IT-Sicherheit 1   exists · used in BSc 50%                [Add]
IITS2  IT-Sicherheit 2   last: SoSe 2026               [Copy from SoSe 2026] [Empty]
IITS3  IT-Sicherheit 3   new                                     [Add empty]
IITS   IT-Sicherheit     inactive                                 (hidden unless "show inactive")
```

### S4. Section edit (inline)

```
Title          [Wahlmodule Informatik            ]
Heading level  ( ) chapter  (•) section
Intro          [Hier steht die Einleitung …                     ]
Outro          [                                                ]
                                                  [Cancel] [Save]
```

### S5. Intro (expanded in the editor)

```
▾ Intro                                                    [Source | Preview]  ✎
  \begin{titlepage} … Modulhandbuch Bachelorstudiengang „Informatik" …
  Stand: 01.10.2026 … \end{titlepage}
  \tableofcontents
  \chapter{Studienverlaufspläne} \label{Studverlplanoption1} …
                                                  [Cancel] [Save]
```

### Read-only view
For users without edit rights (who: see [Roles & Permissions](00c-roles-and-permissions.md)).

S1, S2 (incl. intro) read‑only: no drag handles, no buttons except PDF.

---

## Small Decisions

1. Sections are edited inline in the editor, not on a separate page (old: separate Gruppierung Edit).
2. Published handbooks stay editable with a banner "changes are visible immediately"; only delete is blocked.
3. "Move to…" menu in addition to drag, because handbooks have 40–50 entries.

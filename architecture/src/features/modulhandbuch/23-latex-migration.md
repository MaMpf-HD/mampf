# LaTeX Migration (Suggestion)

How the old LaTeX records become the new fields. Old structure: [Old System: LaTeX Structure](00d-old-latex-structure.md). New design: [LaTeX: Old → New](22-latex.md).

**Principle: take the LaTeX over as it is.** Nothing is cut or parsed; the import only reports what the Dean should look at.

**Assumption:** `Handbook`s, `Section`s (from Gruppierungen) and `SectionEntry`s (from Zusammenstellung) are already imported. The import keeps a mapping old id → new id (old Modulhandbuch + Semester → `Handbook`, Gruppierung → `Section`); the mapping is part of the import, not of the models.

---

## What Maps to What

| Old | New |
|---|---|
| Latex Element **Header** | `LatexLayout`, copied as is; identical sources share one layout; `Handbook#latex_layout_id` points to it |
| Latex Element **Intro** | `Handbook#intro`, unchanged |
| Latex Element **Footer** | dropped (template); anything other than `\end{document}` → report |
| Latex Element **Info** | dropped (kept in the report for reference) |
| Gruppierung **Latex Intro** | `Section#intro`, unchanged |
| Gruppierung **Latex Extro** | `Section#outro`, unchanged; a `\chapter` / `\section` in it → report |
| Gruppierung **Info** | `Section#info` |
| Modulhandbuch `Name` | `Handbook#title` (management) |
| Semester `Start` | `Handbook#issue_date` (management): the term start of the old Semester, for every migrated handbook. The date typed on the old title page stays in `intro` and is not read |

---

## Steps

```
# 1. Header → LatexLayout
for each old (Modulhandbuch, Semester), newest term first:
    source = Header Latex Source, as is
    layout = LatexLayout with exactly this source, or create one
             (name "<Modulhandbuch Kurz> <Semester Kurz>" of its first use)
    handbook.latex_layout_id = layout
default = the layout used by most handbooks of the newest term
report: number of layouts, and which handbooks share each one

# 2. Per old (Modulhandbuch, Semester)
handbook = mapped Handbook
handbook.intro = Intro Latex Source
if Footer is not "\end{document}": report "footer has content"
for each Gruppierung → mapped Section:
    section.intro = Latex Intro
    section.outro = Latex Extro
    section.info  = Info
    if Latex Extro contains \chapter or \section: report "heading in Extro"

# 3. Checks (newest term only)
report every \ref / \pageref without a matching \label in this handbook
report typed section numbers in text ("Section 2.3", "Kapitel 4") for manual fixing
compare the editor numbering with the PDF (\chapter* or own commands in intro): report differences
run Check render once; report errors
```

Notes:

- Only fields are set, and layouts are found by their exact source before one is created, so running it again gives the same result.
- Grouping near-duplicate layouts (e.g. differing only in a comment) is not part of the import; staff can merge them later, or not.
- One transaction per handbook.
- Every report line is listed in the [Import report](../../mockups/modulhandbuch/import-report.html), so the Dean checks each handbook once.
- Older terms are imported for reference only; checks run on the newest term of each program.

---

## Example: Informatik BSc 100%, SoSe 2026

| Old | Becomes |
|---|---|
| Header [788] | `LatexLayout` "Informatik BSc 100 2026 SoSe" (or an existing layout with the same source) |
| Intro | `Handbook#intro`, unchanged (title page, Präambel, TOC, Studienverlaufspläne, `\chapter{Pflichtbereich}`) |
| Gruppierung *01 Pflichtmodule Informatik* | `intro` = "Nachfolgend sind …" (its `\pageref{Studverlplanoption1}` still finds the label in the Intro), `outro` = `\newpage` |
| Extro of *02 Pflichtmodule Mathematik* with `\chapter{Wahlbereich}` | `Section#outro`, unchanged; report "heading in Extro" |
| Footer | nothing |

```admonish note "Heading in an Extro"
"Wahlbereich" stays in the Extro of *02*. It prints correctly as long as *02* stays where it is. The report points to it; the Dean can move it into its own `Section` (chapter, no entries) whenever the order changes.
```

---

## Open Before Building

- [x] ~~Which date for `issue_date` of migrated handbooks?~~ → the old Semester `Start` (term start); the title page is not parsed.

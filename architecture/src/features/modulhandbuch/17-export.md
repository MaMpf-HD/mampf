# Flows & Screens: Export

PDFs of handbooks and single modules. Public web pages: see [Public Pages](19-public-pages.md).

```admonish info "Confirmed: the output is PDF"
The old system has PDF buttons (Draft PDF, PDF, single module PDF). The deliverable is the **PDF**, made with LaTeX; staff can also download the `.tex` source. Old → new LaTeX design: see [LaTeX](22-latex.md).
```

Who may run which export: see [Roles & Permissions](00c-roles-and-permissions.md).

---

## Flows

**E1. Draft PDF of a handbook**
1. Handbook editor (or Handbooks list ⋯) → **Draft PDF**.
2. "Preparing PDF…" → download when ready.
- All `ModuleEdition`s, each with a status mark; watermark "Entwurf / Draft"; empty sections shown.

**E2. Official PDF**
1. Handbook editor → **Draft PDF ▾ → Official PDF** (any handbook status as a preview for users who may edit the handbook; otherwise only for `published` handbooks).
- Only `published` `ModuleEdition`s; empty sections omitted; no watermark.

**E3. Single module PDF**
- Descriptions list row ⋯ / edit page / editor row → **PDF**. The module page as printed.
- Labels in the `ModuleEdition`'s language (no handbook context).
- Quick export from every place that shows a module: one page, no handbook around it (mockups: printable page via the browser, see `exportModulePage` in `mock-data.js`).

**E4. Check all modules render**
1. Handbook editor → **Check render**.
2. Each module is rendered alone; result (S2): "39 ok, 1 failed: IPK (unclosed table in Literature)" → **Open** jumps to the description.
- Run before E1 / E2, especially after migration or big edits.

**E5. Download source**
- Handbook editor → **Draft PDF ▾ → Source**, draft or official filter. For manual fixes outside the system (old Output → Latex).
- A zip with the `.tex` file and the template's class / style files; compiles on its own. See [LaTeX](22-latex.md#engine-and-source-download).

**E6. Export failed**
- PDF fails → message with the failing module(s) (same as E4) instead of a broken file.

---

## Screens

### S1. Export menu (Handbook editor toolbar)

```
[Draft PDF ▾]
  Draft PDF          all descriptions, watermark
  Official PDF       published descriptions only
  ────────────
  Source (draft)
  Source (official)
```

### S2. Check render result

```
Check render · Informatik BSc 100% · WS 2026/27
✓ 38 ok
✕ 1 failed
   IPK  Programmierkurs   Literature: table not closed      [Open]
                                                     [Run again] [Close]
```

### S3. Preparing

```
Preparing Draft PDF … (Informatik BSc 100%, 39 modules)
[Cancel]
→ Ready: MHB_Informatik_BSc_100_WS2026-27_draft.pdf  [Download]
```

- File names: `MHB_<short_name>_<term>[_draft].pdf`.

---

## Small Decisions

1. Official PDF of a draft handbook is a preview for users who may edit the handbook; read‑only users only get it for published handbooks.
2. Single module PDF uses the module's own language for labels.
3. A failed export never returns a half PDF; it lists the failing modules.

---

## Rendering engine

**Decided: LaTeX**, as in the old system. Stored texts are LaTeX fragments (see [Handbooks](04-handbooks.md), [Module Editions](03-module-editions.md)); one template per output (handbook, single module) puts them together. Reasons: the old data is LaTeX, staff want the `.tex` source (E5), and module texts carry a little math. Details: [LaTeX](22-latex.md).

Typst and Markdown storage were considered and dropped: the old texts are LaTeX and would need converting, and the source download would not be LaTeX.

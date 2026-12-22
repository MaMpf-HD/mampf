# Flows & Screens: Public Pages

```admonish warning "⚑ Open: not decided"
* This page assumes a handbook status ("published handbooks", "newest published term"); the handbook status is not decided and preferred not to have (R-HB-11 in [Requirements](00a-requirements.md#handbooks))
* No evidence yet that public pages are used: faculty websites only link official PDFs ([To Verify](pending-thing-need-to-verify.md) §7)
* Copies keep `published`: with a rule like "public with ≥ 1 published description", a freshly prepared term is public at once
* Options: rule of the old scripts (public with ≥ 1 published description) · module pages only · no public pages in v1
```

* Published handbooks and modules on the web, without login
* Replaces the old Output html / JSON scripts
* Roles: [Roles & Permissions](00c-roles-and-permissions.md)

| Who | Sees |
|-----|------|
| Anyone (no login) | published `Handbook`s, published `ModuleEdition`s |
| Dean of Studies | the same + **draft preview** (handbook and module) |

* **URLs** (design, stable; `short_name` and `code`, not database ids):

| Page | URL |
|------|-----|
| Handbook (TOC) | `/modulhandbuch/<program short_name>/<term>` |
| Handbook, newest published term | `/modulhandbuch/<program short_name>` |
| Module | `/modulhandbuch/module/<code>/<term>` |
| Module, newest published term | `/modulhandbuch/module/<code>` |
| Embeddable fragment | same URL + `?embed=1` |
| JSON | same URL + `.json` |

## Flows

**Pu1. Student reads the handbook**
* Institute website → link → handbook page (S1), newest **published** term
* Module click → module page (S2); **Official PDF** button for the whole handbook

**Pu2. Older term**
* Term selector on S1 / S2 → any term with a published handbook / module

**Pu3. Website embeds the TOC** (old `web_display_toc.php`)
* The website includes the `?embed=1` fragment: TOC only, no MaMpf layout

**Pu4. Program consumes JSON** (old `json_code.php`, `json_course.php`)
* Handbook JSON: program, term, sections with module code + name + link
* Module JSON: all printed fields of the edition
* Module list JSON: all active curriculum modules (code, name of the newest published description, subject area; the internal `title` stays internal)
* No `l=` / `encoding=` parameters: one language per module, UTF‑8 only

**Pu5. Preview a draft**
* Dean of Studies: **Show draft** toggle on handbook / module page → draft content with a "Draft" banner
* Never visible without login (old `draft=1` hole closed)
* Lecturers: preview their own description in description edit ([Roles & Permissions](00c-roles-and-permissions.md#changes-against-the-old-system))

**Pu6. Old links** (⚑ list of external sites still needed, [To Verify](pending-thing-need-to-verify.md) §7)
* `…/OUTPUT/web_page_display_course.php?code=IMI1` → redirect to `/modulhandbuch/module/IMI1`
* `…?id_modulhandbuch=13` → redirect via a mapping of old ids to `short_name`

**Pu7. Get a link to share**
* Handbook editor → ⋯ → **Public link** (S3) → copy page / embed / JSON URL
* If not published yet: warning, the link shows the latest published term

## Screens

* Layout: see the mockups; only notes are kept here

* **S1. Public handbook page**: [mockup](../../mockups/modulhandbuch/public-handbook.html)
   * Intro (Präambel, Studienverlaufspläne; title page and TOC skipped) above, or as a collapsible "About this handbook"
* **S2. Public module page**: [mockup](../../mockups/modulhandbuch/public-module.html)
* **S3. Public link dialog**: in the [editor mockup](../../mockups/modulhandbuch/handbook-editor.html)

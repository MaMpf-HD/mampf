# Future Extensions

* Ideas **not** in the first version
* Each notes why it is left out and when it becomes worth building

## Link to MaMpf `Lecture`

* **Idea**: optional link from a `ModuleEdition` to the `Lecture` that teaches it
* **Use**: prefill lecturers, show the description on the lecture page

## Handbook status (draft / published)

```admonish warning "⚑ Not decided whether it is needed"
* v1: a handbook has no status; preferred not to have one
* Points to consider if it is built: R-HB-11 in [Requirements](00a-requirements.md#handbooks)
```

* **Idea**: `Handbook.status` `draft` / `published`; the Dean publishes a handbook (or a whole term)
* **When**: if the system **replaces** the website upload (public pages, stable "current PDF" link)

## Section grouping by kind

* **Today**: section titles are suggested from an enum in code (e.g. `compulsory`, `elective`, `interdisciplinary`, …, each with a German and an English text)
   * only the chosen / typed **text** is saved in `Section#title`
* **Idea**: also save **which** suggestion was picked, as a small stored value on `Section` (e.g. `kind`, with `other` for typed titles)
   * the enum in code is the single source → adding the column later is easy
* **Use**:
   * list or filter sections of the same kind across handbooks ("all elective sections of WS 2026/27")
   * sort or group sections by kind
   * check that every handbook has a compulsory section
   * reports over programs
* **Cost / risk**:
   * the saved kind and the typed title can drift apart if the title is retyped
   * existing sections need a kind (from a title match, else `other`)
* **When**: a good thing to have, but no concrete use case yet; low expectation that it is needed

## Successor between curriculum modules

* **Today**: when staff replace a module by a new code (IOPWR → IOPSC, ISWÖk → ISWEco), the only link is free text in both `info` fields
   * done by staff themselves: create the new module, note in `info`, deactivate the old one ([Base Data flows](11-base-data.md) F1, F2, F3)
* **Idea**: an optional field on the old `CurriculumModule` pointing to its successor (`successor_id`), set by the Dean
* **Use**:
   * the module detail page shows the whole history across both codes (IOPWR's descriptions up to SoSe 2017, then IOPSC's)
   * the public page of an old code can point to the new one
   * "Add module" can hint "IOPWR was replaced by IOPSC" when someone searches the old code
   * the migration could fill it where `info` clearly says "Umbenennung in …" (reported, not guessed)
* **Cost**: one nullable field and a picker; staff must remember to set it
* **When**: ⚑ not sure the staff want it; ask the Studiendekanat

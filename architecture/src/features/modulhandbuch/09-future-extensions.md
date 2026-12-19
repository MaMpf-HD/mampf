# Future Extensions

* Ideas **not** in the first version
* Each notes why it is left out and when it becomes worth building

## Enforced review workflow

```admonish warning "May not be needed"
* v1 keeps the old behavior: `created` / `checked` / `published` is a manual flag ([Review & Publish](14-review-and-publish.md))
   * any value can be set directly
   * saving never changes it
* Build only if several people work on the same descriptions and someone must approve changes before they go live
```

* **Idea**: turn the manual flag into a workflow
* **Fixed order**: `created` → `checked` → `published`; no jump from `created` to `published`
   * the separate release right is already in v1; this only adds the order and the reset
* **Reset on edit**: saving a printed field of a `checked` / `published` description sets it back to `created`
   * printed fields: `language`, `name`, `lv_number`, `ects`, text fields
   * internal fields (`internal_remarks`, `responsible_user_id`): no reset
   * the save asks first and names every affected handbook
* **Invariant**: a `checked` / `published` description always matches the reviewed content (`before_update :reset_status_on_content_change`)
* **When**: together with lecturers editing / creating descriptions, when many people edit texts that were already released

## Lecturers create descriptions

* v1: the assigned lecturer only edits the text of their own, unreleased description ([Roles & Permissions](00c-roles-and-permissions.md))
   * rollout: lecturer editing may ship after the first version; until then the Dean enters the texts
* **Idea** (old Dozent `Neu`, Course Source "03 erstellt durch Dozent"):
   * a lecturer creates a description for an existing module and term
   * becomes responsible; status `created`
   * `created_by_id` already records it
* **When**: if staff need it ([To Verify](pending-thing-need-to-verify.md) §1)

## Link to MaMpf `Lecture`

* **Idea**: optional link from a `ModuleEdition` to the `Lecture` that teaches it
* **Use**: prefill lecturers, show the description on the lecture page

## Export snapshots

* **Idea**: keep a copy of every official export
* **Use**: reproduce an issued PDF later

import { expect, Page, test } from "./_support/fixtures";

test("shows content tab button", async ({ factory, teacher: { page, user } }) => {
  const lecture = await factory.create("lecture", [], { teacher_id: user.id });

  await page.goto(`/lectures/${lecture.id}/edit`);
  await expect(page.getByTestId("content-tab-btn")).toBeVisible();
});

async function searchForUserInTomSelect(
  page: Page,
  containerSelector: string,
  user: any,
  waitForAjax = true,
) {
  const container = page.getByTestId(containerSelector);
  const input = container.locator("input:not([type='hidden'])").first();

  const fillPromise = waitForAjax
    ? page.waitForResponse(resp => resp.url().includes("/users/fill_user_select"))
    : null;
  await input.fill(user.email);
  if (fillPromise) await fillPromise;
}

async function expectUsersInDropdown(
  page: Page,
  containerSelector: string,
  user: any,
  shouldBeVisible: boolean,
) {
  const container = page.getByTestId(containerSelector).first();
  const assertion = shouldBeVisible ? expect(container) : expect(container).not;

  await assertion.toContainText(user.email);
}

test.describe("Lecture people edit page: teacher & editor", () => {
  test.describe("when logged in as teacher", () => {
    test("does not show element to select teacher", async ({ factory, teacher: { page, user } }) => {
      const lecture = await factory.create("lecture", [], { teacher_id: user.id });

      await page.goto(`/lectures/${lecture.id}/edit?tab=people`);

      const teacherSelect = page.getByTestId("teacher-select");
      await expect(teacherSelect.getByTestId("teacher-admin-select")).not.toBeVisible();
      await expect(teacherSelect.getByTestId("teacher-info")).toBeVisible();
    });

    test("prohibits searching for arbitrary users in the editor dropdown",
      async ({ factory, teacher: { page, user }, student }) => {
        const lecture = await factory.create("lecture", [], { teacher_id: user.id });

        await page.goto(`/lectures/${lecture.id}/edit?tab=people`);

        await searchForUserInTomSelect(page, "editor-select", student.user, false);
        await expectUsersInDropdown(page, "editor-select", student.user, false);
      });
  });

  test.describe("when logged in as admin", () => {
    test("allows searching for arbitrary users to assign them as teachers",
      async ({ factory, admin: { page }, teacher }) => {
        const lecture = await factory.create("lecture", [], { teacher_id: teacher.user.id });

        await page.goto(`/lectures/${lecture.id}/edit?tab=people`);

        await searchForUserInTomSelect(page, "teacher-select", teacher.user);
        await expectUsersInDropdown(page, "teacher-select", teacher.user, true);
      });

    test("allows searching for arbitrary users to assign them as editors",
      async ({ factory, admin: { page }, student, teacher }) => {
        const lecture = await factory.create("lecture", [], { teacher_id: teacher.user.id });

        await page.goto(`/lectures/${lecture.id}/edit?tab=people`);

        await searchForUserInTomSelect(page, "editor-select", student.user);
        await expectUsersInDropdown(page, "editor-select", student.user, true);
      });

    test("keeps the fields intact when TomSelect is set up again and cached",
      async ({ factory, admin: { page }, teacher }) => {
        const lecture = await factory.create("lecture", [], { teacher_id: teacher.user.id });
        const errors: string[] = [];
        page.on("pageerror", error => errors.push(error.message));

        await page.goto(`/lectures/${lecture.id}/edit?tab=people`);
        const teacherSelect = page.getByTestId("teacher-admin-select");
        await expect(teacherSelect).toHaveClass(/tomselected/);

        await page.evaluate(() => {
          // A second pass meets the wrappers, which carry the fields' `selectize` class.
          document.dispatchEvent(new Event("turbo:load"));
          document.dispatchEvent(new Event("turbo:before-cache"));
          // A field that kept `tomselected` hands it on to its next wrapper.
          for (const select of document.querySelectorAll("select.selectize")) {
            select.classList.add("tomselected");
          }
          document.dispatchEvent(new Event("turbo:load"));
          document.dispatchEvent(new Event("turbo:before-cache"));
        });

        await expect(teacherSelect).not.toHaveClass(/tomselected/);
        await expect(teacherSelect).toHaveValue(String(teacher.user.id));
        expect(errors).toEqual([]);
      });
  });
});

test.describe("Seminar speakers (existing talk)", () => {
  test("lists the speakers and leaves changing them to the Groups tab",
    async ({ factory, teacher: { page, user: teacher } }) => {
      const seminar = await factory.create("seminar", [], { teacher_id: teacher.id });
      const speaker = await factory.create("confirmed_user", [],
        { name_in_tutorials: "Ada Lovelace" });
      const talk = await factory.create("talk", [],
        { lecture_id: seminar.id, speaker_ids: [speaker.id] });

      await page.goto(`/talks/${talk.id}/edit`);

      await expect(page.getByText("Ada Lovelace")).toBeVisible();
      await expect(page.getByRole("link", { name: "Groups", exact: true }))
        .toHaveAttribute("href", `/lectures/${seminar.id}/edit?tab=groups`);
      await expect(page.getByRole("combobox", { name: "Speaker(s)" })).toHaveCount(0);
    });
});

test.describe("Import Media", () => {
  test("import lesson", async ({ factory, admin: { page } }) => {
    const sourceLecture = await factory.create("lecture", ["with_sparse_toc"]);
    const sourceLesson = await factory.create("valid_lesson", [], { lecture_id: sourceLecture.id });
    const sourceMedium = await factory.create("lesson_medium", ["with_lesson_by_id", "released"],
      { lesson_id: sourceLesson.id });

    const targetLecture = await factory.create("lecture");

    await page.goto(`/lectures/${targetLecture.id}/edit?tab=content`);
    await page.getByRole("button", { name: "Import Media" }).click();
    await page.getByRole("combobox", { name: "Types" }).fill("Les");
    await page.locator("#search_media_types-opt-1").click();
    await page.getByRole("button", { name: "Search" }).click();
    await page.waitForResponse(resp => resp.url().includes("/media/search") && resp.status() === 200);
    await page.locator("#mediaTable").getByText(sourceMedium.description).click();
    await page.getByRole("button", { name: "Import", exact: true }).click();

    await expect(page.getByRole("heading", { name: "Imported Media (1)" })).toBeVisible();
    await expect(page.locator("#importedMediaTable")).toContainText(sourceMedium.description);
  });

  test("reset import lesson", async ({ factory, admin: { page } }) => {
    const sourceLecture = await factory.create("lecture", ["with_sparse_toc"]);
    const sourceLesson1 = await factory.create("valid_lesson", [], { lecture_id: sourceLecture.id });
    const sourceMedium1 = await factory.create("lesson_medium", ["with_lesson_by_id", "released"],
      { lesson_id: sourceLesson1.id });

    const sourceLesson2 = await factory.create("valid_lesson", [], { lecture_id: sourceLecture.id });
    const sourceMedium2 = await factory.create("lesson_medium", ["with_lesson_by_id", "released"],
      { lesson_id: sourceLesson2.id });

    const targetLecture = await factory.create("lecture");

    await page.goto(`/lectures/${targetLecture.id}/edit?tab=content`);
    await page.getByRole("button", { name: "Import Media" }).click();
    await page.getByRole("combobox", { name: "Types" }).fill("Les");
    await page.locator("#search_media_types-opt-1").click();

    const searchPromise = page.waitForResponse(
      resp => resp.url().includes("/media/search") && resp.status() === 200,
    );
    await page.getByRole("button", { name: "Search" }).click();
    await searchPromise;

    await page.locator("#mediaTable").getByText(sourceMedium1.description).click();
    await page.getByRole("button", { name: "Reset" }).click();

    await page.locator("#mediaTable").getByText(sourceMedium2.description).click();
    await page.getByRole("button", { name: "Import", exact: true }).click();
    await expect(page.getByRole("heading", { name: "Imported Media (1)" })).toBeVisible();
    await expect(page.locator("#importedMediaTable")).toContainText(sourceMedium2.description);
    await expect(page.locator("#importedMediaTable")).not.toContainText(sourceMedium1.description);
  });

  test("remove imported lesson", async ({ factory, admin: { page } }) => {
    const sourceLecture = await factory.create("lecture", ["with_sparse_toc"]);
    const sourceLesson = await factory.create("valid_lesson", [], { lecture_id: sourceLecture.id });
    const sourceMedium = await factory.create("lesson_medium", ["with_lesson_by_id", "released"],
      { lesson_id: sourceLesson.id });

    const targetLecture = await factory.create("lecture");
    await factory.create("import", [],
      { medium_id: sourceMedium.id, teachable_id: targetLecture.id, teachable_type: "Lecture" });

    await page.goto(`/lectures/${targetLecture.id}/edit?tab=content`);
    await page.getByRole("button", { name: "Import Media" }).click();
    await expect(page.getByRole("heading", { name: "Imported Media (1)" })).toBeVisible();
    await expect(page.locator("#importedMediaTable")).toContainText(sourceMedium.description);

    await page.getByTitle("Delete").click();
    await expect(page.getByRole("heading", { name: "Imported Media (0)" })).toBeVisible();
    await expect(page.getByText("There are no imported media.")).toBeVisible();
  });
});

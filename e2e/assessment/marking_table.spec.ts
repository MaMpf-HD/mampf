import { expect, test } from "../_support/fixtures";
import { AssessmentDashboardPage } from "../page-objects/assessment_dashboard_page";
import {
  addTask, createAssessedAssignment, createLegacyAssignment, scoreTask,
} from "./helpers";

async function handIn(
  factory: Parameters<typeof createAssessedAssignment>[0],
  assignmentId: number,
  tutorialId: number,
  userId: number,
) {
  // handed in two days ago, so it is in time for a sheet that expired yesterday
  const submission = await factory.create("submission", ["with_manuscript"], {
    assignment_id: assignmentId,
    tutorial_id: tutorialId,
    last_modification_by_users_at: new Date(Date.now() - 2 * 86400000).toISOString(),
  });
  await factory.create("user_submission_join", [], {
    submission_id: submission.id, user_id: userId,
  });
  return submission;
}

test.describe("marking table", () => {
  test("records a hand-in on paper and takes it back", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    await addTask(factory, assessmentId, "Warm-up", 10);
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id,
      tutor_id: tutor.user.id,
      title: "Tuesday group",
    });
    const student = await factory.create("confirmed_user", [], {
      name_in_tutorials: "Ada Lovelace",
    });
    await factory.create("lecture_membership", [], {
      lecture_id: lecture.id, user_id: student.id,
    });
    await factory.create("tutorial_membership", [], {
      tutorial_id: tutorial.id, user_id: student.id,
    });

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const table = tutor.page.getByRole("table");
    const row = table.getByRole("row", { name: /Ada Lovelace/ });
    await expect(row.getByText("Not Submitted")).toBeVisible();
    await expect(row.getByRole("spinbutton")).toBeDisabled();

    await row.getByRole("link", { name: "Record a hand-in on paper or by other means" }).click();
    await expect(row.getByText("Pending Grading")).toBeVisible();
    await expect(row.getByRole("spinbutton")).toBeEnabled();

    await row.getByRole("link", { name: "Take the hand-in record back" }).click();
    await expect(row.getByText("Not Submitted")).toBeVisible();
    await expect(row.getByRole("spinbutton")).toBeDisabled();

    // still the group's table, not the lecture's with a group column
    await expect(table.getByRole("columnheader", { name: "Tutorial" })).toHaveCount(0);
    await expect(table.getByRole("row", { name: /Ada Lovelace/ })).toHaveCount(1);
  });

  // Somebody forgot to join their team's upload; the tutor puts them on it,
  // and the points the team already has come along. Somebody put on by
  // mistake is taken off again from the same row.
  test("puts a member who forgot to join onto the team, with its points, and off again", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    const task = await addTask(factory, assessmentId, "Warm-up", 10);
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id, tutor_id: tutor.user.id, title: "Tuesday group",
    });
    const members = [];
    for (const name of ["Ada Lovelace", "Grace Hopper"]) {
      const student = await factory.create("confirmed_user", [], { name_in_tutorials: name });
      await factory.create("lecture_membership", [], { lecture_id: lecture.id, user_id: student.id });
      members.push(student);
    }
    const [ada] = members;
    await handIn(factory, assignment.id, tutorial.id, ada.id);
    // Before the tutorial memberships: from then on the minutely backfill of
    // the expired sheet may write a blank participation for each of them.
    const adaRow = await factory.create("assessment_participation", [], {
      assessment_id: assessmentId, user_id: ada.id, tutorial_id: tutorial.id,
      submitted_at: new Date(Date.now() - 2 * 86400000).toISOString(),
    });
    await scoreTask(factory, task.id, adaRow.id, 7);
    for (const member of members) {
      await factory.create("tutorial_membership", [], {
        tutorial_id: tutorial.id, user_id: member.id,
      });
    }

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const table = tutor.page.getByRole("table");
    await expect(table.getByRole("row", { name: /Grace Hopper/ }).getByText("Not Submitted"))
      .toBeVisible();

    const teamRow = table.getByRole("row", { name: /Ada Lovelace/ });
    await teamRow.getByRole("button", { name: "Put somebody on this team" }).click();
    await teamRow.getByRole("button", { name: "Grace Hopper" }).click();

    await expect(tutor.page.getByText("Grace Hopper is on the team now.")).toBeVisible();
    const joined = table.getByRole("row", { name: /Ada Lovelace/ });
    await expect(joined).toContainText("Grace Hopper");
    await expect(table.getByRole("row", { name: /Grace Hopper/ })).toHaveCount(1);
    await expect(joined.getByRole("spinbutton", { name: /Warm-up for Ada Lovelace/ }))
      .toHaveValue("7.0");

    await expect(joined.getByRole("img", { name: /^Put on the team by/ })).toHaveCount(1);
    const takeOff = joined.getByRole("button", { name: "Take somebody off this team again" });
    await takeOff.click();
    await joined.getByRole("button", { name: "Grace Hopper", exact: true }).click();

    await expect(tutor.page.getByText("Grace Hopper is no longer on the team.")).toBeVisible();
    await expect(takeOff).toHaveCount(0);
    await expect(table.getByRole("row", { name: /Grace Hopper/ }).getByText("Not Submitted"))
      .toBeVisible();
  });

  // Seven names on a short screen stand in for a group of thirty on a
  // laptop: the tutor narrows the list by typing, or scrolls it to the end.
  test("finds the member to put on the team by name", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    await addTask(factory, assessmentId, "Warm-up", 10);
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id, tutor_id: tutor.user.id, title: "Tuesday group",
    });
    const members = [];
    for (const name of [
      "Ada Lovelace", "Sophie Germain", "Grace Hopper", "Katherine Johnson",
      "Emmy Noether", "Mary Somerville", "Alan Turing",
    ]) {
      const student = await factory.create("confirmed_user", [], { name_in_tutorials: name });
      await factory.create("lecture_membership", [], { lecture_id: lecture.id, user_id: student.id });
      members.push(student);
    }
    await handIn(factory, assignment.id, tutorial.id, members[0].id);
    for (const member of members) {
      await factory.create("tutorial_membership", [], {
        tutorial_id: tutorial.id, user_id: member.id,
      });
    }

    await tutor.page.setViewportSize({ width: 1280, height: 400 });
    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const teamRow = tutor.page.getByRole("table").getByRole("row", { name: /Ada Lovelace/ });
    await teamRow.getByRole("button", { name: "Put somebody on this team" }).click();
    const search = teamRow.getByRole("searchbox", { name: "Search by name" });
    await expect(search).toBeFocused();

    await search.fill("hop");
    await expect(teamRow.getByRole("button", { name: "Grace Hopper" })).toBeVisible();
    await expect(teamRow.getByRole("button", { name: "Alan Turing" })).toBeHidden();

    const noMatch = teamRow.getByText("Nobody by that name is without a team.");
    await search.fill("Lovelace");
    await expect(noMatch).toBeVisible();

    await search.fill("");
    await expect(noMatch).toBeHidden();
    await teamRow.getByRole("button", { name: "Sophie Germain" }).click();
    await expect(tutor.page.getByText("Sophie Germain is on the team now.")).toBeVisible();
    await expect(teamRow).toContainText("Sophie Germain");
  });

  // Where teams may span tutorials, somebody from another group who forgot
  // to join is found by name; the page holds only the tutor's own group.
  test("puts somebody from another tutorial on the team", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    await lecture.update({ cross_tutorial_teams: true });
    await addTask(factory, assessmentId, "Warm-up", 10);
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id, tutor_id: tutor.user.id, title: "Tuesday group",
    });
    const other = await factory.create("tutorial", [], {
      lecture_id: lecture.id, title: "Friday group",
    });
    const ada = await factory.create("confirmed_user", [], { name_in_tutorials: "Ada Lovelace" });
    const clara = await factory.create("confirmed_user", [], { name_in_tutorials: "Clara Wieck" });
    for (const student of [ada, clara]) {
      await factory.create("lecture_membership", [], {
        lecture_id: lecture.id, user_id: student.id,
      });
    }
    await handIn(factory, assignment.id, tutorial.id, ada.id);
    await factory.create("tutorial_membership", [], { tutorial_id: tutorial.id, user_id: ada.id });
    await factory.create("tutorial_membership", [], { tutorial_id: other.id, user_id: clara.id });

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const teamRow = tutor.page.getByRole("table").getByRole("row", { name: /Ada Lovelace/ });
    await teamRow.getByRole("button", { name: "Put somebody on this team" }).click();
    const search = teamRow.getByRole("searchbox", { name: "Search by name" });
    await expect(search).toBeFocused();

    await search.fill("nobody here");
    await expect(teamRow.getByText("Nobody by that name is without a team.")).toBeVisible();

    await search.fill("wie");
    await teamRow.getByRole("button", { name: "Clara Wieck Friday group" }).click();
    await expect(tutor.page.getByText("Clara Wieck is on the team now.")).toBeVisible();
    await expect(teamRow).toContainText("Clara Wieck");
  });

  test("says where the sheet stands and narrows the rows", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    const task = await addTask(factory, assessmentId, "Warm-up", 10);
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id,
      tutor_id: tutor.user.id,
    });
    const students = [];
    for (const name of ["Ada Lovelace", "Grace Hopper"]) {
      const student = await factory.create("confirmed_user", [], {
        name_in_tutorials: name,
      });
      await factory.create("lecture_membership", [], {
        lecture_id: lecture.id, user_id: student.id,
      });
      students.push(student);
    }
    // Before the tutorial memberships, for the backfill: see above.
    const marked = await factory.create("assessment_participation", [], {
      assessment_id: assessmentId,
      user_id: students[0].id,
      tutorial_id: tutorial.id,
      status: "reviewed",
      submitted_at: new Date().toISOString(),
    });
    await scoreTask(factory, task.id, marked.id, 7);
    for (const student of students) {
      await factory.create("tutorial_membership", [], {
        tutorial_id: tutorial.id, user_id: student.id,
      });
    }

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    await expect(tutor.page.getByText("1 handed in · 1 reviewed · 1 not submitted")).toBeVisible();

    const table = tutor.page.getByRole("table");
    await tutor.page.getByLabel("Status").selectOption("Not Submitted");
    await expect(table.getByRole("row", { name: /Ada Lovelace/ })).toBeHidden();
    await expect(table.getByRole("row", { name: /Grace Hopper/ })).toBeVisible();
    await expect(tutor.page.getByText("1 of 2 rows")).toBeVisible();

    await tutor.page.getByLabel("Name").fill("Ada");
    await expect(tutor.page.getByText("No matching rows.")).toBeVisible();

    await tutor.page.getByRole("button", { name: "Reset filters" }).click();
    await expect(table.getByRole("row", { name: /Ada Lovelace/ })).toBeVisible();
    await expect(table.getByRole("row", { name: /Grace Hopper/ })).toBeVisible();
    await expect(tutor.page.getByText("No matching rows.")).toBeHidden();

    await tutor.page.getByLabel("Status").selectOption("Not Submitted");
    await table.getByRole("row", { name: /Grace Hopper/ })
      .getByRole("link", { name: "Record a hand-in on paper or by other means" }).click();
    await expect(table.getByRole("row", { name: /Grace Hopper/ })).toBeHidden();
    await expect(tutor.page.getByText("No matching rows.")).toBeVisible();
    await expect(tutor.page.getByText("2 handed in · 1 reviewed · 1 pending grading")).toBeVisible();
  });

  test("saves one row, then the rest at once", async ({ factory, teacher, tutor }) => {
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    await addTask(factory, assessmentId, "Warm-up", 10);
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id,
      tutor_id: tutor.user.id,
    });
    for (const name of ["Ada Lovelace", "Grace Hopper"]) {
      const student = await factory.create("confirmed_user", [], {
        name_in_tutorials: name,
      });
      await factory.create("lecture_membership", [], {
        lecture_id: lecture.id, user_id: student.id,
      });
      await factory.create("tutorial_membership", [], {
        tutorial_id: tutorial.id, user_id: student.id,
      });
      await handIn(factory, assignment.id, tutorial.id, student.id);
    }

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const table = tutor.page.getByRole("table");
    const ada = table.getByRole("row", { name: /Ada Lovelace/ });
    const grace = table.getByRole("row", { name: /Grace Hopper/ });
    const saveAll = tutor.page.getByRole("button", { name: /Save all changes/ });
    await expect(saveAll).toBeDisabled();

    await ada.getByRole("spinbutton", { name: "Warm-up for Ada Lovelace" }).fill("7");
    await expect(saveAll).toBeEnabled();
    await expect(saveAll).toContainText("1");
    await ada.getByRole("button", { name: "Save this row's points" }).click();
    await expect(ada.getByText("Reviewed")).toBeVisible();
    await expect(tutor.page.getByText("2 handed in · 1 reviewed · 1 pending grading")).toBeVisible();
    // the saved row left the pile of unsaved changes
    await expect(saveAll).toBeDisabled();

    await grace.getByRole("spinbutton", { name: "Warm-up for Grace Hopper" }).fill("4");
    await saveAll.click();
    await expect(grace.getByText("Reviewed")).toBeVisible();
    await expect(tutor.page.getByText("2 handed in · 2 reviewed")).toBeVisible();
    await expect(saveAll).toBeDisabled();
  });

  // Bonus points are allowed, so the table takes more than the maximum and
  // only says so.
  test("points a finger at more than the task's maximum, and still saves it", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    await addTask(factory, assessmentId, "Warm-up", 10);
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id,
      tutor_id: tutor.user.id,
    });
    const student = await factory.create("confirmed_user", [], {
      name_in_tutorials: "Ada Lovelace",
    });
    await factory.create("lecture_membership", [], {
      lecture_id: lecture.id, user_id: student.id,
    });
    await factory.create("tutorial_membership", [], {
      tutorial_id: tutorial.id, user_id: student.id,
    });
    await handIn(factory, assignment.id, tutorial.id, student.id);

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const row = tutor.page.getByRole("row", { name: /Ada Lovelace/ });
    const points = row.getByRole("spinbutton", { name: "Warm-up for Ada Lovelace" });

    const amber = "rgb(255, 193, 7)";
    await points.fill("25");
    await expect(points).toHaveAttribute("title", "More than the task's 10 points");
    await expect(points).toHaveCSS("border-color", amber);

    await points.fill("5");
    await expect(points).toHaveAttribute("title", "");
    await expect(points).not.toHaveCSS("border-color", amber);

    // a value the browser refuses is not over the maximum either
    await points.fill("25");
    await expect(points).toHaveCSS("border-color", amber);
    await points.fill("-1");
    await expect(points).toHaveAttribute("title", "");
    await expect(points).not.toHaveCSS("border-color", amber);

    await points.fill("12");
    await row.getByRole("button", { name: "Save this row's points" }).click();
    await expect(row.getByText("Reviewed")).toBeVisible();
    await expect(points).toHaveValue("12.0");
    await expect(points).toHaveAttribute("title", "More than the task's 10 points");
  });

  // The two selects above the table are the tutor's way from one sheet or
  // group to the next; each option is a page.
  test("moves to another sheet and another group through the selects", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    await addTask(factory, assessmentId, "Warm-up", 10);
    const second = await factory.create("assignment", ["expired"], {
      lecture_id: lecture.id,
      title: "Problem Set 2",
    });
    const monday = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id, tutor_id: tutor.user.id, title: "Monday group",
    });
    const friday = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id, tutor_id: tutor.user.id, title: "Friday group",
    });

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${monday.id}`,
    );

    await tutor.page.getByLabel("Assignment").selectOption({ label: "Problem Set 2" });
    await expect(tutor.page).toHaveURL(new RegExp(`assignment=${second.id}`));
    await expect(tutor.page.getByLabel("Assignment").getByRole("option", { selected: true }))
      .toHaveText("Problem Set 2");

    await tutor.page.getByLabel("Tutorial").selectOption({ label: "Friday group" });
    await expect(tutor.page).toHaveURL(new RegExp(`tutorial=${friday.id}`));
    await expect(tutor.page.getByLabel("Tutorial").getByRole("option", { selected: true }))
      .toHaveText("Friday group");
  });

  test("narrows a sheet from before there were points by name", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment } = await createLegacyAssignment(
      factory, teacher.user.id, "Problem Set 0",
    );
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id,
      tutor_id: tutor.user.id,
    });
    for (const name of ["Ada Lovelace", "Grace Hopper"]) {
      const student = await factory.create("confirmed_user", [], {
        name_in_tutorials: name,
      });
      await factory.create("lecture_membership", [], {
        lecture_id: lecture.id, user_id: student.id,
      });
      await factory.create("tutorial_membership", [], {
        tutorial_id: tutorial.id, user_id: student.id,
      });
      await handIn(factory, assignment.id, tutorial.id, student.id);
    }

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const table = tutor.page.getByRole("table");
    await expect(table.getByRole("columnheader", { name: "Status" })).toHaveCount(0);
    await expect(tutor.page.getByLabel("Status")).toHaveCount(0);

    await tutor.page.getByLabel("Name").fill("Grace");
    await expect(table.getByRole("row", { name: /Ada Lovelace/ })).toBeHidden();
    await expect(table.getByRole("row", { name: /Grace Hopper/ })).toBeVisible();
    await expect(tutor.page.getByText("1 of 2 rows")).toBeVisible();

    await tutor.page.getByRole("button", { name: "Reset filters" }).click();
    await expect(table.getByRole("row", { name: /Ada Lovelace/ })).toBeVisible();
  });

  // From the first row the popup opens into the pinned header; behind the
  // header it is not there for the reader.
  test("keeps the copied-addresses note in front of the header", async ({
    factory,
    teacher,
    tutor,
  }) => {
    await tutor.page.context().grantPermissions(["clipboard-read", "clipboard-write"]);
    const { lecture, assignment, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    await addTask(factory, assessmentId, "Warm-up", 10);
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id,
      tutor_id: tutor.user.id,
    });
    const student = await factory.create("confirmed_user", [], {
      name_in_tutorials: "Ada Lovelace",
    });
    await factory.create("lecture_membership", [], {
      lecture_id: lecture.id, user_id: student.id,
    });
    await factory.create("tutorial_membership", [], {
      tutorial_id: tutorial.id, user_id: student.id,
    });
    await handIn(factory, assignment.id, tutorial.id, student.id);

    await tutor.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const row = tutor.page.getByRole("row", { name: /Ada Lovelace/ });
    await row.getByRole("button", { name: `Copy email address: ${student.email}` }).click();

    const note = tutor.page.getByRole("tooltip");
    await expect(note).toHaveText("The email address has been copied to the clipboard.");
    // hover fails when another element would take the pointer instead
    await note.hover();
  });

  // Tests written in the lecture come back as one alphabetical pile.
  test("sorts the lecture's table by last name and keeps it so", async ({
    factory,
    teacher,
  }) => {
    const { lecture } = await createAssessedAssignment(
      factory, teacher.user.id, "Test 1", ["expired"],
    );
    const people: [string, string, string][] = [
      ["Monday group", "Zoe", "Zander"],
      ["Tuesday group", "Ada", "Adler"],
      ["Monday group", "Ben", "Brandt"],
    ];
    const groups: Record<string, number> = {};
    for (const [group, first, last] of people) {
      groups[group] ??= (await factory.create("tutorial", [], {
        lecture_id: lecture.id, title: group,
      })).id;
      const student = await factory.create("confirmed_user", [], {
        first_name: first, last_name: last, name_in_tutorials: `${first} ${last}`,
      });
      await factory.create("lecture_membership", [], {
        lecture_id: lecture.id, user_id: student.id,
      });
      await factory.create("tutorial_membership", [], {
        tutorial_id: groups[group], user_id: student.id,
      });
    }

    const dashboard = new AssessmentDashboardPage(teacher.page, lecture.id);
    const openPoints = async () => {
      await dashboard.open("Test 1");
      await dashboard.tab("Points").click();
    };
    const names = dashboard.pane.getByRole("row").filter({ hasText: /Zander|Adler|Brandt/ });
    const nameSwitch = dashboard.pane.getByRole("button", { name: "Team" });

    await openPoints();
    await expect(names).toHaveText([/Brandt/, /Zander/, /Adler/]);

    await nameSwitch.click();
    await expect(names).toHaveText([/Adler/, /Brandt/, /Zander/]);

    await openPoints();
    await expect(names).toHaveText([/Adler/, /Brandt/, /Zander/]);

    await nameSwitch.click();
    await expect(names).toHaveText([/Brandt/, /Zander/, /Adler/]);
  });

  // Sorting moves the rows; what was typed and not saved must survive it, and
  // a row drawn anew under another id must keep its place.
  test("keeps typed points and a redrawn row's place when sorting", async ({
    factory,
    teacher,
  }) => {
    const { lecture, assessmentId } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    await addTask(factory, assessmentId, "Warm-up", 10);
    const people: [string, string][] = [["Zoe", "Zander"], ["Ben", "Brandt"]];
    const tutorial = await factory.create("tutorial", [], {
      lecture_id: lecture.id, title: "Monday group",
    });
    for (const [first, last] of people) {
      const student = await factory.create("confirmed_user", [], {
        first_name: first, last_name: last, name_in_tutorials: `${first} ${last}`,
      });
      await factory.create("lecture_membership", [], {
        lecture_id: lecture.id, user_id: student.id,
      });
      await factory.create("tutorial_membership", [], {
        tutorial_id: tutorial.id, user_id: student.id,
      });
    }

    const dashboard = new AssessmentDashboardPage(teacher.page, lecture.id);
    await dashboard.open("Problem Set 1");
    await dashboard.tab("Points").click();
    const pane = dashboard.pane;
    const names = pane.getByRole("row").filter({ hasText: /Zander|Brandt/ });
    const ben = pane.getByRole("row", { name: /Ben Brandt/ });

    // The first paper hand-in draws the row anew, under the participation's id.
    await ben.getByRole("link", { name: "Record a hand-in on paper or by other means" }).click();
    await expect(ben.getByText("Pending Grading")).toBeVisible();

    await ben.getByRole("spinbutton").fill("7");
    await pane.getByRole("button", { name: "Team" }).click();
    await expect(names).toHaveText([/Brandt/, /Zander/]);
    await pane.getByRole("button", { name: "Team" }).click();
    await expect(names).toHaveText([/Brandt/, /Zander/]);

    await expect(ben.getByRole("spinbutton")).toHaveValue("7");
    await ben.getByRole("button", { name: "Save this row's points" }).click();
    await expect(ben.getByText("Reviewed")).toBeVisible();
  });

  // Sorting starts the pages over, so the first page is the start of the pile.
  test("cuts the lecture's table into pages in the order it is sorted", async ({
    factory,
    teacher,
  }) => {
    const { lecture } = await createAssessedAssignment(
      factory, teacher.user.id, "Test 1", ["expired"],
    );
    // Twelve people; the second group holds the start of the alphabet.
    const lastNames = ["Moll", "Nagel", "Ott", "Pohl", "Quast", "Rau",
      "Abel", "Berg", "Cramer", "Dorn", "Eck", "Fink"];
    const groups: number[] = [];
    for (const title of ["Monday group", "Tuesday group"]) {
      groups.push((await factory.create("tutorial", [], { lecture_id: lecture.id, title })).id);
    }
    for (const [index, last] of lastNames.entries()) {
      const student = await factory.create("confirmed_user", [], {
        first_name: "Kim", last_name: last, name_in_tutorials: `Kim ${last}`,
      });
      await factory.create("lecture_membership", [], {
        lecture_id: lecture.id, user_id: student.id,
      });
      await factory.create("tutorial_membership", [], {
        tutorial_id: groups[index < 6 ? 0 : 1], user_id: student.id,
      });
    }

    const dashboard = new AssessmentDashboardPage(teacher.page, lecture.id);
    await dashboard.open("Test 1");
    await dashboard.tab("Points").click();
    const pane = dashboard.pane;
    await pane.getByLabel("Per page").selectOption("10");
    const shown = pane.getByRole("row").filter({ hasText: /Kim / });

    await expect(pane.getByText("Rows 1–10 of 12").first()).toBeVisible();
    await expect(shown.first()).toHaveText(/Moll/);

    await pane.getByRole("button", { name: "Team" }).click();
    await expect(shown.first()).toHaveText(/Abel/);
    await expect(shown).toHaveCount(10);

    await pane.getByRole("button", { name: "Next" }).first().click();
    await expect(shown).toHaveText([/Quast/, /Rau/]);
  });

  test("lets the lecture's teacher upload corrections for a group", async ({
    factory,
    teacher,
    tutor,
  }) => {
    const { lecture, assignment } = await createAssessedAssignment(
      factory, teacher.user.id, "Problem Set 1", ["expired"],
    );
    const tutorial = await factory.create("tutorial", ["with_tutor_by_id"], {
      lecture_id: lecture.id,
      tutor_id: tutor.user.id,
    });
    const student = await factory.create("confirmed_user", [], {
      name_in_tutorials: "Ada Lovelace",
    });
    await factory.create("lecture_membership", [], {
      lecture_id: lecture.id, user_id: student.id,
    });
    await factory.create("tutorial_membership", [], {
      tutorial_id: tutorial.id, user_id: student.id,
    });
    await handIn(factory, assignment.id, tutorial.id, student.id);

    await teacher.page.goto(
      `/lectures/${lecture.id}/tutorials?assignment=${assignment.id}&tutorial=${tutorial.id}`,
    );
    const row = teacher.page.getByRole("row", { name: /Ada Lovelace/ });
    await expect(row.getByRole("link", { name: "Upload correction" })).toBeVisible();

    await teacher.page.getByRole("button", { name: "More actions" }).click();
    await teacher.page.getByRole("button", { name: "Bulk upload of corrections" }).click();
    await expect(teacher.page.getByRole("heading", { name: /Bulk upload of corrections/ }))
      .toBeVisible();
  });
});

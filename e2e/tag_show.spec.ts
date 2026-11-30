import { expect, Page, test } from "./_support/fixtures";
import { FactoryBot, FactoryBotObject } from "./_support/factorybot";
import { subscribeToLecture } from "./user_registration/helpers";

type TagNeighbourhood = {
  tag: FactoryBotObject;
  kernel: FactoryBotObject;
  image: FactoryBotObject;
  linearMap: FactoryBotObject;
  ringTheory: FactoryBotObject;
  section: FactoryBotObject;
};

/**
 * Creates a tag with two related tags ("Kernel", "Image") and one tag that is
 * two steps away ("Linear map"), all in a section of a lecture the user has
 * bookmarked. A third related tag ("Ring theory") is not part of any of the
 * user's lectures. The tag has a worked example, an exercise and a question.
 */
async function createTagNeighbourhood(factory: FactoryBot, userId: number):
Promise<TagNeighbourhood> {
  const lecture = await factory.create("lecture", ["released_for_all"]);
  await subscribeToLecture(factory, lecture, userId);
  const chapter = await factory.create("chapter", [], { lecture_id: lecture.id });
  const section = await factory.create("section", [],
    { chapter_id: chapter.id, title: "Homomorphisms" });

  const tag = await factory.create("tag", [], { title: "Group homomorphism" });
  const kernel = await factory.create("tag", [], { title: "Kernel" });
  const image = await factory.create("tag", [], { title: "Image" });
  const linearMap = await factory.create("tag", [], { title: "Linear map" });
  const ringTheory = await factory.create("tag", [], { title: "Ring theory" });

  for (const t of [tag, kernel, image, linearMap]) {
    await factory.create("section_tag_join", [], { section_id: section.id, tag_id: t.id });
  }
  await factory.create("relation", [], { tag_id: tag.id, related_tag_id: kernel.id });
  await factory.create("relation", [], { tag_id: tag.id, related_tag_id: image.id });
  await factory.create("relation", [], { tag_id: kernel.id, related_tag_id: linearMap.id });
  await factory.create("relation", [], { tag_id: tag.id, related_tag_id: ringTheory.id });

  for (const [sort, description] of [["WorkedExample", "Cyclic groups"],
    ["Exercise", "Sheet 7"]]) {
    const medium = await factory.create("lecture_medium", ["with_lecture_by_id"],
      { lecture_id: lecture.id, sort, description, released: "all" });
    await factory.create("medium_tag_join", [], { medium_id: medium.id, tag_id: tag.id });
  }
  const question = await factory.createNoValidate("question", ["with_stuff"],
    { teachable_type: "Lecture", teachable_id: lecture.id, released: "all" });
  await factory.create("medium_tag_join", [], { medium_id: question.id, tag_id: tag.id });

  return { tag, kernel, image, linearMap, ringTheory, section };
}

function relatedMedia(page: Page) {
  return page.getByRole("complementary", { name: "Related media" });
}

test.describe("tag page", () => {
  test("shows the graph and the related media",
    async ({ factory, student: { page, user } }) => {
      const { tag } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);

      await expect(page.getByRole("img",
        { name: "Neighbourhood graph of the tag Group homomorphism" })).toBeVisible();
      await expect(page.getByRole("link", { name: /external tab/ })).toHaveCount(0);

      const media = relatedMedia(page);
      await expect(media.getByRole("tab", { name: "Media 2" })).toBeVisible();
      await expect(media.getByRole("link", { name: "Cyclic groups" })).toBeVisible();
      await expect(media.getByRole("link", { name: "Sheet 7" })).toBeVisible();
      await expect(media.getByText("Random quiz from 1 question")).toBeVisible();
      await expect(media.getByRole("button", { name: "Start quiz" })).toBeVisible();
    });

  test("filters the related media by type",
    async ({ factory, student: { page, user } }) => {
      const { tag } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);

      const media = relatedMedia(page);
      await media.getByRole("button", { name: "Exercise 1" }).click();
      await expect(media.getByRole("link", { name: "Sheet 7" })).toBeVisible();
      await expect(media.getByRole("link", { name: "Cyclic groups" })).toBeHidden();

      await media.getByRole("button", { name: "All 2" }).click();
      await expect(media.getByRole("link", { name: "Cyclic groups" })).toBeVisible();
    });

  test("lists the related sections",
    async ({ factory, student: { page, user } }) => {
      const { tag } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);

      const media = relatedMedia(page);
      await media.getByRole("tab", { name: "Sections 1" }).click();
      await expect(media.getByRole("link", { name: /Homomorphisms/ })).toBeVisible();
    });

  test("shows the tags of the user's lectures or all tags",
    async ({ factory, student: { page, user } }) => {
      const { tag } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);

      // the graph is a canvas, its text alternative lists the tags
      const directlyRelated = page.getByRole("region", { name: "Directly related" });
      await expect(directlyRelated.getByRole("link", { name: "Kernel" })).toBeAttached();
      await expect(directlyRelated.getByRole("link", { name: "Image" })).toBeAttached();
      const twoStepsAway = page.getByRole("region", { name: "Two steps away" });
      await expect(twoStepsAway.getByRole("link", { name: "Linear map" })).toBeAttached();
      await expect(page.getByRole("link", { name: "Ring theory" })).toHaveCount(0);

      await page.getByRole("link", { name: "All", exact: true }).click();
      await expect(page).toHaveURL(/scope=all/);
      await expect(directlyRelated.getByRole("link", { name: "Ring theory" })).toBeAttached();
    });

  test("opens a related tag without reloading the whole page",
    async ({ factory, student: { page, user } }) => {
      const { tag, kernel } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);
      const navbar = page.getByRole("navigation").first();
      await navbar.evaluate((nav) => {
        nav.dataset.e2eMarker = "still here";
      });

      await page.getByRole("link", { name: "Kernel" }).press("Enter");
      await expect(page).toHaveURL(new RegExp(`/tags/${kernel.id}\\?`));
      await expect(page.getByRole("heading", { name: "Kernel", level: 1 })).toBeAttached();
      await expect(navbar).toHaveAttribute("data-e2e-marker", "still here");
      const media = relatedMedia(page);
      await expect(media.getByRole("link", { name: "Cyclic groups" })).toHaveCount(0);
    });

  test.describe("on a phone", () => {
    test.use({ viewport: { width: 390, height: 844 } });

    test("shows the scope filter and the media in a sheet",
      async ({ factory, student: { page, user } }) => {
        const { tag } = await createTagNeighbourhood(factory, user.id);
        await page.goto(`/tags/${tag.id}`);

        await expect(page.getByRole("link", { name: "My lectures" })).toBeVisible();

        const media = relatedMedia(page);
        await expect(media.getByRole("link", { name: "Cyclic groups" })).toBeVisible();
        await media.getByRole("button", { name: "Show more or less of the related media" })
          .click();
        await expect(media.getByRole("link", { name: "Sheet 7" })).toBeInViewport();
      });
  });
});

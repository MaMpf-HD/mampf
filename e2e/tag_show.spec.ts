import { expect, Page, test } from "./_support/fixtures";
import { FactoryBot, FactoryBotObject } from "./_support/factorybot";
import { subscribeToLecture } from "./user_registration/helpers";

type TagNeighbourhood = {
  tag: FactoryBotObject;
  kernel: FactoryBotObject;
  image: FactoryBotObject;
  linearMap: FactoryBotObject;
  ringTheory: FactoryBotObject;
  vectorSpace: FactoryBotObject;
  section: FactoryBotObject;
};

/**
 * Creates a tag with two related tags ("Kernel", "Image"), one tag that is
 * two steps away ("Linear map") and one that is three steps away
 * ("Vector space"), all in a section of a lecture the user has bookmarked.
 * A third related tag ("Ring theory") is not part of any of the user's
 * lectures. The tag has a worked example, an exercise and a question.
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
  const vectorSpace = await factory.create("tag", [], { title: "Vector space" });

  for (const t of [tag, kernel, image, linearMap, vectorSpace]) {
    await factory.create("section_tag_join", [], { section_id: section.id, tag_id: t.id });
  }
  await factory.create("relation", [], { tag_id: tag.id, related_tag_id: kernel.id });
  await factory.create("relation", [], { tag_id: tag.id, related_tag_id: image.id });
  await factory.create("relation", [], { tag_id: kernel.id, related_tag_id: linearMap.id });
  await factory.create("relation", [], { tag_id: tag.id, related_tag_id: ringTheory.id });
  await factory.create("relation", [], { tag_id: linearMap.id, related_tag_id: vectorSpace.id });

  for (const [sort, description] of [["WorkedExample", "Cyclic groups"],
    ["Exercise", "Sheet 7"]]) {
    const medium = await factory.create("lecture_medium", ["with_lecture_by_id"],
      { lecture_id: lecture.id, sort, description, released: "all" });
    await factory.create("medium_tag_join", [], { medium_id: medium.id, tag_id: tag.id });
  }
  const question = await factory.createNoValidate("question", ["with_stuff"],
    { teachable_type: "Lecture", teachable_id: lecture.id, released: "all" });
  await factory.create("medium_tag_join", [], { medium_id: question.id, tag_id: tag.id });

  return { tag, kernel, image, linearMap, ringTheory, vectorSpace, section };
}

function relatedMedia(page: Page) {
  return page.getByRole("complementary", { name: "Related media" });
}

function graph(page: Page) {
  return page.getByRole("group", { name: "Graph of related tags" });
}

/** Centre of a tag in the graph, in page coordinates. */
async function centreOf(page: Page, title: string) {
  const box = await graph(page).getByRole("link", { name: title }).locator(".tag-node-dot")
    .boundingBox();
  if (!box) throw new Error(`${title} is not shown`);
  return { x: box.x + box.width / 2, y: box.y + box.height / 2 };
}

test.describe("tag page", () => {
  test("shows the graph and the related media",
    async ({ factory, student: { page, user } }) => {
      const { tag } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);

      await expect(graph(page).getByRole("link", { name: "Group homomorphism" }))
        .toBeVisible();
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

      for (const title of ["Kernel", "Image", "Linear map"]) {
        await expect(graph(page).getByRole("link", { name: title })).toBeVisible();
      }
      await expect(graph(page).getByRole("link", { name: "Ring theory" })).toHaveCount(0);

      await page.getByRole("link", { name: "All", exact: true }).click();
      await expect(page).toHaveURL(/scope=all/);
      await expect(graph(page).getByRole("link", { name: "Ring theory" })).toBeVisible();
    });

  test("opens a related tag without reloading the page or the graph",
    async ({ factory, student: { page, user } }) => {
      const { tag, kernel } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);
      for (const element of [page.getByRole("navigation").first(), graph(page)]) {
        await element.evaluate((e) => {
          e.dataset.e2eMarker = "still here";
        });
      }

      await graph(page).getByRole("link", { name: "Kernel" }).click();
      await expect(page).toHaveURL(new RegExp(`/tags/${kernel.id}\\?`));
      await expect(page.getByRole("heading", { name: "Kernel", level: 1 })).toBeAttached();
      await expect(graph(page).getByRole("link", { name: "Kernel" }))
        .toHaveAttribute("aria-current", "true");
      await expect(page.getByRole("navigation").first())
        .toHaveAttribute("data-e2e-marker", "still here");
      await expect(graph(page)).toHaveAttribute("data-e2e-marker", "still here");
      const media = relatedMedia(page);
      await expect(media.getByRole("link", { name: "Cyclic groups" })).toHaveCount(0);
    });

  test("expands the graph around an opened tag",
    async ({ factory, student: { page, user } }) => {
      const { tag } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);
      await expect(graph(page).getByRole("link", { name: "Vector space" })).toHaveCount(0);

      await graph(page).getByRole("link", { name: "Linear map" }).click();
      await expect(graph(page).getByRole("link", { name: "Vector space" })).toBeVisible();
      await expect(graph(page).getByRole("link", { name: "Group homomorphism" }))
        .toBeVisible();
    });

  test("folds and unfolds the tags behind a link",
    async ({ factory, student: { page, user } }) => {
      const { tag } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);

      await graph(page).getByRole("button", { name: "Hide the tags behind Kernel" }).click();
      await expect(graph(page).getByRole("link", { name: "Linear map" })).toHaveCount(0);
      await expect(graph(page).getByRole("link", { name: "Image" })).toBeVisible();

      await graph(page).getByRole("button", { name: "Show the tags behind Kernel" }).click();
      await expect(graph(page).getByRole("link", { name: "Linear map" })).toBeVisible();
    });

  test("lets tags spring back after dragging them",
    async ({ factory, student: { page, user } }) => {
      const { tag } = await createTagNeighbourhood(factory, user.id);
      await page.goto(`/tags/${tag.id}`);
      const url = page.url();
      const start = await centreOf(page, "Image");

      await page.mouse.move(start.x, start.y);
      await page.mouse.down();
      await page.mouse.move(start.x + 120, start.y + 80, { steps: 10 });
      await expect.poll(async () => (await centreOf(page, "Image")).x).toBeGreaterThan(start.x + 100);
      await page.mouse.up();

      await expect.poll(async () => {
        const now = await centreOf(page, "Image");
        return Math.hypot(now.x - start.x, now.y - start.y);
      }).toBeLessThan(20);
      expect(page.url()).toBe(url);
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

import { User } from "./_support/auth";
import { callBackend } from "./_support/backend";
import { expect, Page, test } from "./_support/fixtures";

declare global {
  interface Window {
    Turbo: {
      visit: (_path: string) => void;
      renderStreamMessage: (_html: string) => void;
    };
    $: { ajaxSettings: { converters: Record<string, (_text: string) => string> } };
    scriptAnswerRan?: boolean;
    ranWithNonce?: boolean;
    ranWithoutNonce?: boolean;
  }
}

/**
 * Signing in through the form is a visit by Turbo: the document of the login
 * page stays, and with it the nonce of its policy, while the session changes.
 * Script answers have to run with the nonce of the document.
 */
test("runs script answers after signing in through the form",
  async ({ page, request, factory }) => {
    const medium = await factory.create("lesson_medium", ["with_video", "released"]);
    const user = await callBackend(request, "user_creator", { role: "student" }) as User;
    await page.goto("/users/sign_in");
    await page.getByLabel("Email").fill(user.email);
    await page.getByLabel("Password").fill(user.password);
    await page.getByRole("button", { name: "Login", exact: true }).click();
    await expect(page).not.toHaveURL(/sign_in/);

    // Like a click on a link, this keeps the document.
    await page.evaluate((path) => {
      window.Turbo.visit(path);
    }, `/media/${medium.id}/show_comments`);

    // The form arrives as a script answer to a request of rails-ujs.
    await page.getByRole("button", { name: "New Comment" }).click();
    await expect(page.getByTestId("comment-new-textarea")).toBeVisible();

    // jQuery passes the script answers to its requests through this converter.
    const ran = await page.evaluate(() => {
      window.$.ajaxSettings.converters["text script"]("window.scriptAnswerRan = true");
      return window.scriptAnswerRan;
    });
    expect(ran).toBe(true);
  });

/** An inline script as an injection brings it: without a nonce. */
const injectedScript = "<script>window.ranWithoutNonce = true;</script>";

/** An inline script as MaMpf renders it: with the nonce of the page. */
function scriptWithNonce(nonce: string | undefined) {
  return `<script nonce="${nonce}">window.ranWithNonce = true;</script>`;
}

/** The nonce that the meta tag of the document names. */
function pageNonce(page: Page) {
  return page.evaluate(() =>
    document.querySelector<HTMLMetaElement>("meta[name=csp-nonce]")?.content);
}

/**
 * Turbo hands a nonce to the scripts it renders. An injected script still must
 * not run: the policy blocks it, as it would on a full page load.
 */
test.describe("an injected script that Turbo renders", () => {
  let nonce: string | undefined;

  test.beforeEach(async ({ page }) => {
    await page.goto("/users/sign_in");
    nonce = await pageNonce(page);
    expect(nonce).toBeTruthy();
  });

  test.afterEach(async ({ page, cspViolations }) => {
    await expect.poll(() => cspViolations)
      .toEqual([expect.objectContaining({ directive: "script-src-elem", blocked: "inline" })]);
    expect(await page.evaluate(() => window.ranWithoutNonce)).toBeUndefined();
    cspViolations.length = 0;
  });

  test("does not run in a visit", async ({ page }) => {
    await page.route("**/users/sign_in", async (route) => {
      const response = await route.fetch();
      const body = (await response.text())
        .replace("</body>", `${scriptWithNonce(nonce)}${injectedScript}</body>`);
      await route.fulfill({ response, body });
    });

    await page.evaluate(() => {
      window.Turbo.visit("/users/sign_in");
    });

    await expect.poll(() => page.evaluate(() => window.ranWithNonce)).toBe(true);
    // The visit asked for the nonce of the page, so it is still the one there.
    expect(await pageNonce(page)).toBe(nonce);
  });

  test("does not run in a frame", async ({ page }) => {
    await page.route("**/csp-probe", route => route.fulfill({
      contentType: "text/html",
      body: `<html><body><turbo-frame id="csp-probe">${injectedScript}`
        + "<p>Framed</p></turbo-frame></body></html>",
    }));

    await page.evaluate(() => {
      document.body.insertAdjacentHTML(
        "beforeend", "<turbo-frame id=\"csp-probe\" src=\"/csp-probe\"></turbo-frame>");
    });

    await expect(page.getByText("Framed")).toBeVisible();
  });

  test("does not run in a stream", async ({ page }) => {
    await page.evaluate((html) => {
      document.body.insertAdjacentHTML("beforeend", "<div id=\"csp-probe\"></div>");
      window.Turbo.renderStreamMessage(
        "<turbo-stream action=\"append\" target=\"csp-probe\"><template>"
        + `${html}<p>Streamed</p></template></turbo-stream>`);
    }, `${scriptWithNonce(nonce)}${injectedScript}`);

    await expect(page.getByText("Streamed")).toBeVisible();
    await expect.poll(() => page.evaluate(() => window.ranWithNonce)).toBe(true);
  });
});

/**
 * A <style> element can restyle a whole page, so one applies only with the
 * nonce of the page. The ones that Turbo and Trix add on every page apply.
 */
test.describe("a style element", () => {
  test.beforeEach(async ({ page }) => {
    await page.goto("/users/sign_in");
  });

  test("of Turbo and Trix applies", async ({ page }) => {
    const applied = (selector: string, text: string) => page.evaluate(
      ([selector, text]) => Array.from(document.querySelectorAll("style"))
        .filter(style => style.matches(selector) && style.textContent.includes(text))
        .map(style => style.sheet !== null),
      [selector, text]);

    expect(await applied("style", ".turbo-progress-bar")).toEqual([true]);
    expect(await applied("[data-tag-name=trix-editor]", "trix-editor")).toEqual([true]);
  });

  test("applies with the nonce of the page", async ({ page }) => {
    const nonce = await pageNonce(page);
    const visibility = await page.evaluate((nonce) => {
      document.body.insertAdjacentHTML("beforeend",
        `<style nonce="${nonce}">body { visibility: hidden; }</style>`);
      return getComputedStyle(document.body).visibility;
    }, nonce);

    expect(visibility).toBe("hidden");
  });

  test("does not apply without it", async ({ page, cspViolations }) => {
    const visibility = await page.evaluate(() => {
      document.body.insertAdjacentHTML("beforeend",
        "<style>body { visibility: hidden; }</style>");
      return getComputedStyle(document.body).visibility;
    });

    expect(visibility).toBe("visible");
    await expect.poll(() => cspViolations)
      .toEqual([expect.objectContaining({ directive: "style-src-elem", blocked: "inline" })]);
    cspViolations.length = 0;
  });
});

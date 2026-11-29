import { bypassHeaders, expect, test } from "./fixtures";

// Quick checks that a deploy is basically healthy. Logged-out only: no test
// account, no database writes, no emails, no payments.
// Starter file from ship-kit: replace the three lists with this project's pages.

const publicPages = ["/"];

for (const path of publicPages) {
  test(`public page loads: ${path}`, async ({ page }) => {
    const crashes: string[] = [];
    page.on("pageerror", (err) => crashes.push(err.message));

    const response = await page.goto(path, { waitUntil: "domcontentloaded" });
    expect(response, "no response").not.toBeNull();
    expect(response!.status(), `HTTP status for ${path}`).toBeLessThan(400);
    // Still on the page we asked for (not bounced to Vercel's login or an error page).
    expect(new URL(page.url()).pathname).toBe(path);
    await expect(page.locator("body")).not.toBeEmpty();
    await page.waitForLoadState("load");
    expect(crashes, "uncaught errors in the browser").toEqual([]);
  });
}

// Pages that should send a logged-out visitor to the login page.
const protectedPages: string[] = [];
const loginPath = /\/login/;

for (const path of protectedPages) {
  test(`logged-out visit to ${path} goes to login`, async ({ page }) => {
    await page.goto(path);
    await expect(page).toHaveURL(loginPath);
  });
}

// APIs that should refuse a logged-out call with 401.
const protectedApis: string[] = [];

for (const path of protectedApis) {
  test(`logged-out API call is refused: ${path}`, async ({ request }) => {
    // The API itself must answer 401, at the same path (not a redirect to login).
    const res = await request.get(path, { headers: bypassHeaders });
    expect(res.status(), `status for ${path}`).toBe(401);
    expect(new URL(res.url()).pathname).toBe(new URL(path, "http://x").pathname);
  });
}

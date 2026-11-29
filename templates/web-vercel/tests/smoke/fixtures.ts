import { test as baseTest } from "@playwright/test";

// Vercel's preview bypass header goes only to the preview's own origin, never to
// third parties the pages load (Cloudflare Turnstile, analytics).
const base = new URL(process.env.SMOKE_BASE_URL ?? "http://localhost:3000");
const bypass = process.env.VERCEL_AUTOMATION_BYPASS_SECRET;

export const bypassHeaders: Record<string, string> = bypass
  ? { "x-vercel-protection-bypass": bypass }
  : {};

export const test = baseTest.extend<{ previewBypass: void }>({
  previewBypass: [
    async ({ context }, use) => {
      if (bypass) {
        await context.route("**/*", (route) => {
          const sameOrigin = new URL(route.request().url()).origin === base.origin;
          return sameOrigin
            ? route.continue({ headers: { ...route.request().headers(), ...bypassHeaders } })
            : route.continue();
        });
      }
      await use();
    },
    { auto: true },
  ],
});

export { expect } from "@playwright/test";

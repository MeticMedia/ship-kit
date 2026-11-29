import { defineConfig, devices } from "@playwright/test";

// Smoke tests run against a deployed URL (a Vercel preview), not a local server.
// SMOKE_BASE_URL: the deployment to test.
// VERCEL_AUTOMATION_BYPASS_SECRET: lets the tests past Vercel's preview login.
// It is added in tests/smoke/fixtures.ts, only for requests to the preview itself.

export default defineConfig({
  testDir: "tests/smoke",
  timeout: 30_000,
  retries: process.env.CI ? 1 : 0,
  reporter: process.env.CI ? [["list"], ["html", { open: "never" }]] : "list",
  use: {
    baseURL: process.env.SMOKE_BASE_URL ?? "http://localhost:3000",
    trace: "retain-on-failure",
  },
  projects: [{ name: "chromium", use: { ...devices["Desktop Chrome"] } }],
});

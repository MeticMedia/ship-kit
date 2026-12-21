import { expect, test } from "@playwright/test";

// Starter file from ship-kit: list this project's webhook addresses below.
//
// Outside services (payment, shipping, e-signature providers and so on) call
// these addresses from their own servers. A hosting firewall's bot protection
// can't always tell them from a bot, and a blocked webhook fails silently: the
// service gets a challenge, retries, gives up, and nothing on the site looks
// wrong. Emails stop, orders stop updating, and nobody notices for weeks.
//
// Each test calls an address the way such a service does (a plain HTTP client,
// no browser, no secret) and checks that the answer comes from the app's own
// code (its "unauthorized" or "bad request" reply) and not from the firewall.
// It uses Playwright's `request`, not `page`, on purpose: the page fixture in
// fixtures.ts adds Vercel's bypass header, which is exactly what must not
// happen here.
//
// Tagged @scheduled, so these run after every production deploy AND on the
// daily scheduled check (ship-scheduled-smoke.yml), which catches a firewall
// change made without a deploy.
//
// Only list addresses the firewall is meant to let through (a bypass rule, or
// bot protection that only logs). Some providers are let through as "verified
// bots" by the host; a call from a test runner is still challenged, so those
// can't be checked this way: leave them out.
const webhooks: { path: string; refusedWith: number }[] = [
  // { path: "/api/example/webhook", refusedWith: 401 },
];

// A preview sits behind Vercel's login, which answers 401 by itself, so the
// check would pass without proving anything. The firewall only matters on the
// live site.
const live = process.env.IS_PRODUCTION === "true";

for (const { path, refusedWith } of webhooks) {
  test(`webhook is reachable from outside: ${path} @scheduled`, async ({ request }) => {
    test.skip(!live, "only meaningful against the live site");
    const res = await request.post(path, { data: { event: "smoke-test" } });
    expect(
      res.headers()["x-vercel-mitigated"],
      `${path} was stopped by Vercel's firewall; add or restore its bypass rule (Vercel → Firewall)`,
    ).toBeUndefined();
    expect(res.status(), `status for ${path} with no secret`).toBe(refusedWith);
  });
}

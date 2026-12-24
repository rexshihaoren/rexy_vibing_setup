---
name: browser-testing
invocation: model-invoked
description: Verify web behavior end-to-end in a real browser via browser/CDP automation tools (e.g. Playwright). Use when user says "test in browser", "check the UI", "e2e test", "verify the page", or when correctness depends on rendered DOM, network, or console.
---

# Browser Testing

Drive a real browser to verify behavior unit tests can't see: rendering, navigation, network, console errors.

## When to use

- The change touches UI, routing, forms, or client-side state.
- A bug only reproduces against the running app.
- You need DOM/console/network evidence, not assumptions.

## Loop

1. **Navigate** to the app (dev server URL). Confirm the page loads.
2. **Act** — click/fill/select as a user would. Use selectors that match real intent, not brittle positional ones.
3. **Observe** — read visible text / DOM; assert on the specific element, not "page didn't crash".
4. **Check console + network** — a passing DOM with console errors is not a pass.
5. **Screenshot** the key state for the record.
6. **Repeat** the exact steps to confirm determinism.

## Rules

- Assert on the symptom the user described.
- Prefer stable selectors (role, test-id, visible text) over positional ones.
- Clean up: close the browser/session when done.
- If you can't reproduce in the browser, say so and list what you tried — don't claim a pass.

Pairs with `/diagnose` — the browser is often the feedback loop.

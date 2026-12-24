---
name: writing-plans
invocation: user-invoked
description: Turn an approved spec or design into a step-by-step implementation plan. Use after a design/spec is approved, when user says "make a plan", "write the plan", "break this down", or before starting a multi-step task.
---

# Writing Plans

Convert an approved design into an ordered, verifiable implementation plan. The output is a plan doc, not code.

## Rules

- **One plan = one deliverable.** If it needs two independent outcomes, split it.
- **Steps are small and verifiable** — each step has a check that proves it worked.
- **Plan the tests first.** For each behavior change, the step that adds the failing check precedes the step that makes it pass.
- **Order by dependency.** A step never depends on a later step.
- **No code in the plan** beyond signature-level sketches.

## Format

Save to `docs/superpowers/plans/YYYY-MM-DD-<topic>.md`.

```
### Task N: <outcome>
**Files:** create/modify <paths>
- [ ] Step 1: <action>
- [ ] Step 2: Run <command>. Expected: <result>
```

End every task with a verification step and a commit step.

## Anti-patterns

- Horizontal slicing (all models, then all views) — slice vertically (one behavior end-to-end at a time).
- Mixing investigation with implementation — spike first, then plan.
- Steps with no expected output — unfalsifiable.

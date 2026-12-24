---
name: zoom-out
invocation: user-invoked
description: Tell the agent to zoom out and give broader context or a higher-level perspective. Use when you're unfamiliar with a section of code or need to understand how it fits into the bigger picture.
---

I don't know this area of code well. Go up a layer of abstraction.

## Process

1. **Scope** — name the entry point (file, function, feature) I asked about.
2. **Map** — list the modules that touch it, using the project's domain glossary vocabulary.
3. **Flow** — trace one typical path through them (caller → module → side effect).
4. **Boundaries** — what is in this area vs. out of scope.
5. **Glossary check** — flag any unfamiliar terms; map them to known concepts.

## Output shape

```
Scope: <entry point>
Map:
  - <module A> — <one-line responsibility>
  - <module B> — <one-line responsibility>
Flow: <caller> → <A> → <B> → <side effect>
Boundaries: in: <...>; out: <...>
Open questions: <domain terms to clarify>
```

Prefer the project's `CONTEXT.md` and `AGENTS.md` vocabulary. Do not dive into implementation details — that is the zoom-in job.

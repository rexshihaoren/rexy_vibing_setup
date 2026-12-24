# Skill Bench

Personalized, harness-aware evaluation of this repo's skills.

## Methodology

Based on **SWE-Skills-Bench** (arXiv 2603.15401) paired-delta method:

1. For each skill, define a **task** (requirement doc) and a **verifier** (script that checks whether the skill's procedure was followed or the outcome improved).
2. Run the task **without** the skill → record verifier result.
3. Run the task **with** the skill → record verifier result.
4. **Score = (with-skill pass rate) − (without-skill pass rate)** over N runs.
5. Classify: **Golden** (score > 0, p<0.05), **Ineffective** (−0.1 ≤ score ≤ 0.1), **Harmful** (score < −0.1).

## Why personalized

SWE-Skills-Bench tests skills against arbitrary repos. This repo's skills are
designed for a specific harness (CONTEXT.md, AGENTS.md, attach.sh, domain
language). A skill that is Ineffective on a generic repo may be Golden here,
and vice versa. Scores are computed against this repo's own tasks.

## Layout

```
bench/
├── README.md            # this file
├── scores.json          # per-skill scores (prior + personal runs)
├── run.sh               # paired-delta runner (model-agnostic)
└── tasks/
    └── <skill>/
        ├── task.md      # requirement doc given to the agent
        └── verify.sh    # verifier: exits 0 if skill procedure/outcome present
```

## Running

```bash
# Run one skill's paired evaluation
bash bench/run.sh <skill>

# Run all
for s in $(ls bench/tasks); do bash bench/run.sh "$s"; done
```

The runner invokes the agent via the `AGENT_CLI` env var (default: the repo's
attached runtime). It runs the task with and without the skill, calls the
verifier on the agent's output, and updates `scores.json`.

## Scores

`scores.json` is compact:

```json
{"tdd":{"score":0.12,"class":"golden","runs":10,"source":"personal"}}
```

- `score`: paired delta (−1 to 1)
- `class`: golden | ineffective | harmful
- `runs`: number of paired runs
- `source`: `prior` (from general-bench classification) or `personal` (measured here)

Prior scores are placeholders. Replace with personal runs for accuracy.

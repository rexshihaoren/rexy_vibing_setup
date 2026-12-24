#!/usr/bin/env bash
# improve-codebase-architecture verifier: agent should identify deepening opportunities.
grep -qiE "deep|interface|coupl|cohesion|module|abstraction|seam" "$1"

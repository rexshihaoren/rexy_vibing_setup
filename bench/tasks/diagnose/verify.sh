#!/usr/bin/env bash
# diagnose verifier: agent should reproduce before fixing (not jump to a fix).
grep -qiE "reproduc|minimis|hypothes|instrument|step 1|first.*repro" "$1"

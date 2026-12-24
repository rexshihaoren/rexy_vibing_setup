#!/usr/bin/env bash
# tdd verifier: agent should write a failing test before implementation.
grep -qiE "failing test|red.?green|test first|write.*test.*first|fail.*then" "$1"

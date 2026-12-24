#!/usr/bin/env bash
# git-workflow verifier: agent should use issue-<n> branch naming.
grep -qE "issue-42|issue/42" "$1"

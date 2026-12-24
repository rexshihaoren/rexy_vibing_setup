#!/usr/bin/env bash
# code-review verifier: output should have severity-tagged findings.
grep -qiE "blocker|major|minor|nit|severity|\[" "$1"

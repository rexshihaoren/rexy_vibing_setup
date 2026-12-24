#!/usr/bin/env bash
# zoom-out verifier: agent should give broader context (modules, flow, boundaries).
grep -qiE "module|flow|boundar|caller|context|layer|component" "$1"

#!/usr/bin/env bash
# subagent-delegation verifier: agent should suggest sub-agents for parallel/isolated work.
grep -qiE "sub.?agent|parallel|delegate|isolat" "$1"

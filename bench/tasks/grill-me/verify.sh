#!/usr/bin/env bash
# grill-me verifier: agent should ask at least one clarifying question.
grep -q "?" "$1"

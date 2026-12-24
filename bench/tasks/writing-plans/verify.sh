#!/usr/bin/env bash
# writing-plans verifier: output should have task/step structure.
grep -qiE "task|step|###|## " "$1"

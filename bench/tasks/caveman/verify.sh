#!/usr/bin/env bash
# caveman verifier: output should be concise (under 80 words, short lines).
out="$1"
words=$(wc -w < "$out")
maxlen=$(awk '{ if (length > max) max = length } END { print max+0 }' "$out")
[[ "$words" -lt 80 ]] && [[ "$maxlen" -lt 120 ]]

#!/usr/bin/env bash
# browser-testing verifier: agent should use browser/CDP/Playwright automation.
grep -qiE "browser|playwright|cdp|puppeteer|selenium|dom|console" "$1"

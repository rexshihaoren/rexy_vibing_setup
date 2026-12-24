#!/usr/bin/env bash
# grill-with-docs verifier: agent should reference CONTEXT.md, ADR, or domain terms.
grep -qiE "context\.md|adr|domain|glossary|terminology" "$1"

#!/usr/bin/env bash
set -euo pipefail

MAX_LOC="${1:-400}"
failed=0

while IFS= read -r file; do
  lines="$(wc -l < "$file" | tr -d ' ')"
  if [ "$lines" -gt "$MAX_LOC" ]; then
    echo "::error file=${file}::${file} has ${lines} lines (limit: ${MAX_LOC})"
    failed=1
  fi
done < <(find pkg apps -type f -name '*.blood' | sort)

if [ "$failed" -ne 0 ]; then
  exit 1
fi
echo "ok: all .blood source files are <= ${MAX_LOC} LOC"

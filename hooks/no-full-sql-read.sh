#!/bin/bash
input=$(cat)
path=$(jq -r '.tool_input.file_path // ""' <<<"$input")
limit=$(jq -r '.tool_input.limit // empty' <<<"$input")
if [[ "$path" == *.sql && ( -z "$limit" || "$limit" -gt 200 ) ]]; then
  echo "Don't read whole .sql files. Grep for what you need, then Read with offset/limit (max 200 lines)." >&2
  exit 2
fi
exit 0
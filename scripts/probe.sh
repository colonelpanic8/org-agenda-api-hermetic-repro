#!/usr/bin/env bash
set -euo pipefail

PORT="${ORG_REPRO_PORT:-2025}"
BASE_URL="${ORG_REPRO_BASE_URL:-http://127.0.0.1:${PORT}}"

call_endpoint() {
  local path="$1"
  local url="${BASE_URL}${path}"
  local tmp_file
  local code
  local body_limit
  local body_size

  tmp_file="$(mktemp)"
  code="$(curl -sS -o "$tmp_file" -w "%{http_code}" "$url" || true)"
  body_limit="${ORG_REPRO_BODY_LIMIT:-1600}"
  body_size="$(wc -c < "$tmp_file")"

  echo ""
  echo "==> ${path}"
  echo "HTTP ${code}"
  if [[ "${ORG_REPRO_FULL_BODY:-0}" == "1" || "$body_size" -le "$body_limit" ]]; then
    cat "$tmp_file"
  else
    head -c "$body_limit" "$tmp_file"
    echo ""
    echo "... (truncated; set ORG_REPRO_FULL_BODY=1 for full body)"
  fi
  rm -f "$tmp_file"
}

call_endpoint "/health"
call_endpoint "/habit-config"
call_endpoint "/agenda?span=day&include_overdue=true"
call_endpoint "/all-habit-statuses"
call_endpoint "/get-all-habit-statuses"

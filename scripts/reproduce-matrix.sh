#!/usr/bin/env bash
set -euo pipefail

ROOT="${ORG_REPRO_ROOT:-$PWD}"
LOAD_PATH="${ORG_AGENDA_API_LOAD_PATH:-}"

if [[ -z "${EMACS_PINNED_BIN:-}" || -z "${EMACS_NIXPKGS_BIN:-}" ]]; then
  echo "EMACS_PINNED_BIN and EMACS_NIXPKGS_BIN must be set" >&2
  exit 1
fi

if [[ -z "$LOAD_PATH" ]]; then
  echo "ORG_AGENDA_API_LOAD_PATH must be set" >&2
  exit 1
fi

run_variant() {
  local variant="$1"
  local port="$2"
  local emacs_bin="$3"
  local emacsclient_bin="$4"
  local out_file="$ROOT/.runtime/${variant}/probe-output.txt"

  mkdir -p "$ROOT/.runtime/${variant}"

  echo ""
  echo "### Running variant: ${variant} (port ${port})"

  ORG_REPRO_VARIANT="$variant" \
  ORG_REPRO_PORT="$port" \
  ORG_REPRO_SOCKET_NAME="org-api-repro-${variant}" \
  ORG_REPRO_ROOT="$ROOT" \
  ORG_AGENDA_API_LOAD_PATH="$LOAD_PATH" \
  EMACS_BIN="$emacs_bin" \
  EMACSCLIENT_BIN="$emacsclient_bin" \
  "$ROOT/scripts/start-repro.sh"

  ORG_REPRO_PORT="$port" ORG_REPRO_ROOT="$ROOT" "$ROOT/scripts/probe.sh" | tee "$out_file"

  ORG_REPRO_VARIANT="$variant" \
  ORG_REPRO_SOCKET_NAME="org-api-repro-${variant}" \
  ORG_REPRO_ROOT="$ROOT" \
  EMACSCLIENT_BIN="$emacsclient_bin" \
  "$ROOT/scripts/stop-repro.sh"

  echo "Saved probe output to $out_file"
}

run_variant "pinned" "2025" "$EMACS_PINNED_BIN" "${EMACS_PINNED_CLIENT_BIN:-emacsclient}"
run_variant "nixpkgs" "2026" "$EMACS_NIXPKGS_BIN" "${EMACS_NIXPKGS_CLIENT_BIN:-emacsclient}"

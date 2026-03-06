#!/usr/bin/env bash
set -euo pipefail

ROOT="${ORG_REPRO_ROOT:-$PWD}"
VARIANT="${ORG_REPRO_VARIANT:-manual}"
SOCKET="${ORG_REPRO_SOCKET_NAME:-org-api-repro-${VARIANT}}"
EMACSCLIENT_BIN="${EMACSCLIENT_BIN:-emacsclient}"
RUNTIME_DIR="${ORG_REPRO_RUNTIME_DIR:-$ROOT/.runtime/${VARIANT}}"
PID_FILE="$RUNTIME_DIR/emacs.pid"

if "$EMACSCLIENT_BIN" -s "$SOCKET" -e "(kill-emacs)" >/dev/null 2>&1; then
  echo "Stopped daemon on socket $SOCKET via emacsclient"
elif [[ -f "$PID_FILE" ]]; then
  PID="$(cat "$PID_FILE")"
  if kill -0 "$PID" >/dev/null 2>&1; then
    kill "$PID" >/dev/null 2>&1 || true
    echo "Stopped daemon by PID $PID"
  else
    echo "No running process for recorded PID $PID"
  fi
else
  echo "No daemon found for socket $SOCKET"
fi

rm -f "$PID_FILE"

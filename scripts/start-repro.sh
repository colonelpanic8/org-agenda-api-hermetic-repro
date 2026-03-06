#!/usr/bin/env bash
set -euo pipefail

ROOT="${ORG_REPRO_ROOT:-$PWD}"
VARIANT="${ORG_REPRO_VARIANT:-manual}"
PORT="${ORG_REPRO_PORT:-2025}"
SOCKET="${ORG_REPRO_SOCKET_NAME:-org-api-repro-${VARIANT}}"
EMACS_BIN="${EMACS_BIN:-emacs}"
EMACSCLIENT_BIN="${EMACSCLIENT_BIN:-emacsclient}"
INIT_FILE="${ORG_REPRO_INIT:-$ROOT/init/cristian-repro-init.el}"
AGENDA_DIR="${ORG_REPRO_AGENDA_DIR:-$ROOT/fixtures}"
RUNTIME_DIR="${ORG_REPRO_RUNTIME_DIR:-$ROOT/.runtime/${VARIANT}}"
PID_FILE="$RUNTIME_DIR/emacs.pid"
LOG_FILE="${ORG_REPRO_LOG_FILE:-$RUNTIME_DIR/emacs.log}"

mkdir -p "$RUNTIME_DIR"
: > "$LOG_FILE"

if [[ ! -f "$INIT_FILE" ]]; then
  echo "Missing init file: $INIT_FILE" >&2
  exit 1
fi

if [[ ! -d "$AGENDA_DIR" ]]; then
  echo "Missing agenda directory: $AGENDA_DIR" >&2
  exit 1
fi

if "$EMACSCLIENT_BIN" -s "$SOCKET" -e "(emacs-pid)" >/dev/null 2>&1; then
  echo "Repro daemon already running on socket $SOCKET"
  echo "Port: $PORT"
  exit 0
fi

export ORG_REPRO_PORT="$PORT"
export ORG_REPRO_SOCKET_NAME="$SOCKET"
export ORG_REPRO_VARIANT="$VARIANT"
export ORG_REPRO_AGENDA_DIR="$AGENDA_DIR"

echo "Starting org-agenda-api repro daemon"
echo "  variant: $VARIANT"
echo "  port: $PORT"
echo "  socket: $SOCKET"
echo "  agenda: $AGENDA_DIR"
echo "  log: $LOG_FILE"

"$EMACS_BIN" -Q --daemon="$SOCKET" \
  --eval "(setq user-emacs-directory \"$RUNTIME_DIR/\")" \
  --load "$INIT_FILE" >>"$LOG_FILE" 2>&1

for _ in $(seq 1 40); do
  if curl -fsS "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then
    if DAEMON_PID="$("$EMACSCLIENT_BIN" -s "$SOCKET" -e "(emacs-pid)" 2>/dev/null | tr -cd '0-9')"; then
      if [[ -n "$DAEMON_PID" ]]; then
        echo "$DAEMON_PID" > "$PID_FILE"
      fi
    fi
    echo "Daemon is healthy on http://127.0.0.1:${PORT}"
    exit 0
  fi
  sleep 0.5
done

echo "Health check failed after startup; last log lines:" >&2
tail -n 80 "$LOG_FILE" >&2
exit 1

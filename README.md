# org-agenda-api-hermetic-repro

Hermetic reproduction harness for non-container org-agenda-api setups, based on the Cristian email thread.

## Goal

Reproduce issues from a custom `init.el` + `emacs --daemon` workflow while keeping package versions pinned and switchable.

This repo gives you two reproducible variants:

- `pinned`: `org-window-habit` from `colonelpanic8/org-window-habit` input
- `nixpkgs`: `org-window-habit` from nixpkgs Emacs packages (useful to surface drift)

## Quick start

Run from repo root.

```bash
# Start daemon with pinned org-window-habit on port 2025
nix run .#start-pinned

# Probe key endpoints (includes old and new habit endpoint names)
nix run .#probe

# Stop daemon
nix run .#stop
```

Run the comparison matrix:

```bash
nix run .#matrix
```

It runs both variants (`pinned` on `2025`, `nixpkgs` on `2026`) and stores probe output under `.runtime/<variant>/probe-output.txt`.

## Using your own org files

Point the harness at a real agenda directory:

```bash
ORG_REPRO_AGENDA_DIR=/absolute/path/to/org/files nix run .#start-pinned
```

Then probe:

```bash
ORG_REPRO_PORT=2025 nix run .#probe
```

## Notes for Cristian-style debugging

- This uses a custom init file at `init/cristian-repro-init.el`.
- It starts Emacs as a daemon and calls `org-agenda-api-start` from init.
- The current habit aggregate endpoint is `/all-habit-statuses`.
- The legacy `/get-all-habit-statuses` is intentionally probed to confirm whether 404 is expected in your version.

## Useful commands to ask users to run

```bash
# 1) Run both variants and save output
nix run .#matrix

# 2) Show recent Emacs logs for pinned variant
tail -n 120 .runtime/pinned/emacs.log

# 3) Probe manually against the running server
curl -s "http://127.0.0.1:2025/agenda?span=day&include_overdue=true"
```

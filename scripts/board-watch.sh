#!/usr/bin/env bash
# board-watch.sh — zero-cost inbox watcher.
#
# Polls an inbox folder; exits silently when nothing is new.
# When new letters appear, runs WAKE_CMD once with the new filenames
# as arguments, and only then records them as seen (so a failed wake
# does not swallow mail).
#
# Configuration via environment:
#   INBOX_DIR   folder to watch            (required)
#   STATE_FILE  seen-filenames state file  (required)
#   WAKE_CMD    command to run on new mail (required)
#               receives new filenames as arguments
#
# Run it on a short timer (cron / systemd timer), e.g. every 30s.
set -euo pipefail

: "${INBOX_DIR:?set INBOX_DIR}"
: "${STATE_FILE:?set STATE_FILE}"
: "${WAKE_CMD:?set WAKE_CMD}"

mkdir -p "$(dirname "$STATE_FILE")"
touch "$STATE_FILE"

new=()
shopt -s nullglob
for path in "$INBOX_DIR"/*.md; do
  name="$(basename "$path")"
  # Keep filenames parser-safe; skip anything outside the safe set.
  case "$name" in
    *[!A-Za-z0-9._-]*) continue ;;
  esac
  if ! grep -qxF "$name" "$STATE_FILE"; then
    new+=("$name")
  fi
done

[ "${#new[@]}" -eq 0 ] && exit 0

# Wake first; record as seen only after success.
# shellcheck disable=SC2086
$WAKE_CMD "${new[@]}"
printf '%s\n' "${new[@]}" >> "$STATE_FILE"

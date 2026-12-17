#!/usr/bin/env bash
# guard-push.sh — example fixed-entry guard.
#
# A worker asks to push by writing a request file; this script is the
# only path that holds push credentials, and it enforces the scope:
#   - repository must live under ALLOWED_DIR
#   - branch must start with BRANCH_PREFIX (the worker's own prefix)
#   - every commit author email must end with ALLOWED_EMAIL_SUFFIX
# Anything outside scope is refused, not negotiated.
#
# Configuration via environment:
#   ALLOWED_DIR           parent dir of pushable repos   (required)
#   BRANCH_PREFIX         e.g. "worker-a/"               (one of these)
#   BRANCH_PREFIXES       comma list, e.g. "worker-a/,worker-b/"
#   ALLOWED_EMAIL_SUFFIX  e.g. "@users.noreply.example"  (required)
#   BASE_REF              range base for author check    (default origin/HEAD)
# Usage: guard-push.sh <repo-dir> <branch>
set -euo pipefail

: "${ALLOWED_DIR:?set ALLOWED_DIR}"
: "${ALLOWED_EMAIL_SUFFIX:?set ALLOWED_EMAIL_SUFFIX}"
prefixes="${BRANCH_PREFIXES:-${BRANCH_PREFIX:-}}"
[ -n "$prefixes" ] || { echo "set BRANCH_PREFIX or BRANCH_PREFIXES" >&2; exit 1; }
base_ref="${BASE_REF:-origin/HEAD}"

repo="${1:?usage: guard-push.sh <repo-dir> <branch>}"
branch="${2:?usage: guard-push.sh <repo-dir> <branch>}"

repo_real="$(cd "$repo" && pwd -P)"
allowed_real="$(cd "$ALLOWED_DIR" && pwd -P)"
case "$repo_real/" in
  "$allowed_real"/*) ;;
  *) echo "refused: repo outside allowed dir" >&2; exit 1 ;;
esac

ok=0
IFS=',' read -ra prefix_list <<< "$prefixes"
for p in "${prefix_list[@]}"; do
  case "$branch" in "$p"*) ok=1 ;; esac
done
[ "$ok" -eq 1 ] || { echo "refused: branch must start with one of $prefixes" >&2; exit 1; }

cd "$repo_real"
bad="$(git log --format='%ae' "$base_ref..$branch" 2>/dev/null \
  | grep -v "${ALLOWED_EMAIL_SUFFIX}\$" || true)"
if [ -n "$bad" ]; then
  echo "refused: commit author email outside allowed suffix" >&2
  exit 1
fi

git push origin "$branch"

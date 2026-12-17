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
#   BRANCH_PREFIX         e.g. "worker-a/"               (required)
#   ALLOWED_EMAIL_SUFFIX  e.g. "@users.noreply.example"  (required)
# Usage: guard-push.sh <repo-dir> <branch>
set -euo pipefail

: "${ALLOWED_DIR:?set ALLOWED_DIR}"
: "${BRANCH_PREFIX:?set BRANCH_PREFIX}"
: "${ALLOWED_EMAIL_SUFFIX:?set ALLOWED_EMAIL_SUFFIX}"

repo="${1:?usage: guard-push.sh <repo-dir> <branch>}"
branch="${2:?usage: guard-push.sh <repo-dir> <branch>}"

repo_real="$(cd "$repo" && pwd -P)"
allowed_real="$(cd "$ALLOWED_DIR" && pwd -P)"
case "$repo_real/" in
  "$allowed_real"/*) ;;
  *) echo "refused: repo outside allowed dir" >&2; exit 1 ;;
esac

case "$branch" in
  "$BRANCH_PREFIX"*) ;;
  *) echo "refused: branch must start with $BRANCH_PREFIX" >&2; exit 1 ;;
esac

cd "$repo_real"
bad="$(git log --format='%ae' "origin/HEAD..$branch" 2>/dev/null \
  | grep -v "${ALLOWED_EMAIL_SUFFIX}\$" || true)"
if [ -n "$bad" ]; then
  echo "refused: commit author email outside allowed suffix" >&2
  exit 1
fi

git push origin "$branch"

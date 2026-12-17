#!/usr/bin/env bash
# Self-test with fake data only. Exits non-zero on any failure.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# --- board-watch: silent when empty, wakes once on new mail, no re-wake
mkdir -p "$tmp/inbox"
printf '#!/usr/bin/env bash\ntouch "%s/woke"\n' "$tmp" > "$tmp/wake.sh"
chmod +x "$tmp/wake.sh"
export INBOX_DIR="$tmp/inbox" STATE_FILE="$tmp/seen.txt"
export WAKE_CMD="$tmp/wake.sh"
bash scripts/board-watch.sh
[ ! -e "$tmp/woke" ] || { echo "FAIL: woke on empty inbox"; exit 1; }

echo "[ID 1]" > "$tmp/inbox/task-demo-1.md"
bash scripts/board-watch.sh
[ -e "$tmp/woke" ] || { echo "FAIL: did not wake on new letter"; exit 1; }

rm "$tmp/woke"
bash scripts/board-watch.sh
[ ! -e "$tmp/woke" ] || { echo "FAIL: re-woke for seen letter"; exit 1; }
echo "board-watch OK"

# --- guard-push: refuses out-of-scope branch and repo
mkdir -p "$tmp/allowed/repo" "$tmp/elsewhere"
export ALLOWED_DIR="$tmp/allowed" BRANCH_PREFIX="worker-a/"
export ALLOWED_EMAIL_SUFFIX="@users.noreply.example"

if bash scripts/guard-push.sh "$tmp/allowed/repo" "main" 2>/dev/null; then
  echo "FAIL: guard allowed non-prefixed branch"; exit 1
fi
if bash scripts/guard-push.sh "$tmp/elsewhere" "worker-a/x" 2>/dev/null; then
  echo "FAIL: guard allowed repo outside allowed dir"; exit 1
fi
if BRANCH_PREFIXES="worker-a/,worker-b/" bash scripts/guard-push.sh "$tmp/allowed/repo" "worker-c/x" 2>/dev/null; then
  echo "FAIL: guard allowed branch outside prefix list"; exit 1
fi
echo "guard-push OK"

echo "ALL TESTS PASSED"

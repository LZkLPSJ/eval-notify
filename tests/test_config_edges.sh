#!/usr/bin/env bash
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd -- "$TEST_DIR/.." && pwd)
# shellcheck source=../lib/eval-notify.sh
. "$ROOT_DIR/lib/eval-notify.sh"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

failures=0

check_fails() {
  local label="$1"
  local file="$2"
  if validate_config "$file" >/dev/null 2>&1; then
    printf 'not ok - %s\n' "$label" >&2
    failures=$((failures + 1))
  else
    printf 'ok - %s\n' "$label"
  fi
}

missing_key="$tmp_dir/missing-key.json"
cat > "$missing_key" <<'JSON'
{
  "app_name": "eval-notify",
  "urgency": "normal",
  "fallback": "terminal",
  "log_file": "/tmp/history.log"
}
JSON
check_fails "rejects a missing timeout" "$missing_key"

bad_timeout="$tmp_dir/bad-timeout.json"
cat > "$bad_timeout" <<'JSON'
{
  "app_name": "eval-notify",
  "urgency": "normal",
  "timeout_seconds": "soon",
  "fallback": "terminal",
  "log_file": "/tmp/history.log"
}
JSON
check_fails "rejects a non-numeric timeout" "$bad_timeout"

silent_config="$tmp_dir/silent.json"
cat > "$silent_config" <<'JSON'
{
  "app_name": "eval-notify",
  "urgency": "low",
  "timeout_seconds": 3,
  "fallback": "silent",
  "log_file": "/tmp/history.log"
}
JSON
if validate_config "$silent_config"; then
  printf 'ok - accepts silent fallback\n'
else
  printf 'not ok - accepts silent fallback\n' >&2
  failures=$((failures + 1))
fi

if [ "$failures" -ne 0 ]; then
  printf '%s edge test(s) failed\n' "$failures" >&2
  exit 1
fi

printf 'all edge tests passed\n'

#!/usr/bin/env bash
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd -- "$TEST_DIR/.." && pwd)
# shellcheck source=../lib/eval-notify.sh
. "$ROOT_DIR/lib/eval-notify.sh"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

failures=0

assert_eq() {
  local expected="$1"
  local actual="$2"
  local label="$3"
  if [ "$expected" != "$actual" ]; then
    printf 'not ok - %s\n' "$label" >&2
    printf 'expected: %s\n' "$expected" >&2
    printf 'actual:   %s\n' "$actual" >&2
    failures=$((failures + 1))
  else
    printf 'ok - %s\n' "$label"
  fi
}

config="$tmp_dir/config.json"
cat > "$config" <<'JSON'
{
  "app_name": "eval-notify",
  "urgency": "normal",
  "timeout_seconds": 8,
  "fallback": "terminal",
  "log_file": "~/.local/state/eval-notify/history.log"
}
JSON

assert_eq "eval-notify" "$(config_get "$config" app_name)" "reads string values"
assert_eq "8" "$(config_get "$config" timeout_seconds)" "reads numeric values"
assert_eq "${HOME:-}/.local/state/eval-notify/history.log" "$(expand_home "$(config_get "$config" log_file)")" "expands home prefix"

if validate_config "$config"; then
  printf 'ok - accepts a complete config\n'
else
  printf 'not ok - accepts a complete config\n' >&2
  failures=$((failures + 1))
fi

bad_config="$tmp_dir/bad.json"
cat > "$bad_config" <<'JSON'
{
  "app_name": "eval-notify",
  "urgency": "loud",
  "timeout_seconds": 8,
  "fallback": "terminal",
  "log_file": "/tmp/history.log"
}
JSON

if validate_config "$bad_config"; then
  printf 'not ok - rejects invalid urgency\n' >&2
  failures=$((failures + 1))
else
  printf 'ok - rejects invalid urgency\n'
fi

log_file="$tmp_dir/history.log"
log_event "$log_file" "success" "nightly" "nightly finished with status success"
if [ -s "$log_file" ]; then
  printf 'ok - writes the history log\n'
else
  printf 'not ok - writes the history log\n' >&2
  failures=$((failures + 1))
fi

if [ "$failures" -ne 0 ]; then
  printf '%s test(s) failed\n' "$failures" >&2
  exit 1
fi

printf 'all tests passed\n'

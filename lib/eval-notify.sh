# shellcheck shell=bash

config_get() {
  local file="$1"
  local key="$2"
  local value

  value=$(sed -n "s/^[[:space:]]*\"${key}\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$file" | head -n 1)
  if [ -z "$value" ]; then
    value=$(sed -n "s/^[[:space:]]*\"${key}\"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p" "$file" | head -n 1)
  fi
  printf '%s' "$value"
}

expand_home() {
  local path="$1"
  case "$path" in
    "~/"*) printf '%s/%s' "${HOME:-}" "${path#\~/}" ;;
    *) printf '%s' "$path" ;;
  esac
}

validate_config() {
  local file="$1"
  local key value

  if [ ! -r "$file" ]; then
    printf 'config file is not readable: %s\n' "$file" >&2
    return 1
  fi

  for key in app_name urgency timeout_seconds fallback log_file; do
    value=$(config_get "$file" "$key")
    if [ -z "$value" ]; then
      printf 'missing config key: %s\n' "$key" >&2
      return 1
    fi
  done

  case "$(config_get "$file" urgency)" in
    low|normal|critical) ;;
    *) printf 'invalid urgency value\n' >&2; return 1 ;;
  esac

  case "$(config_get "$file" timeout_seconds)" in
    ''|*[!0-9]*) printf 'timeout_seconds must be numeric\n' >&2; return 1 ;;
  esac

  case "$(config_get "$file" fallback)" in
    terminal|silent) ;;
    *) printf 'invalid fallback value\n' >&2; return 1 ;;
  esac

  return 0
}

format_title() {
  printf 'Evaluation %s' "$1"
}

format_body() {
  printf '%s finished with status %s' "$1" "$2"
}

log_event() {
  local log_file="$1"
  local status="$2"
  local label="$3"
  local message="$4"
  local dir
  local timestamp

  dir=$(dirname -- "$log_file")
  mkdir -p -- "$dir"
  timestamp=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
  printf '%s\t%s\t%s\t%s\n' "$timestamp" "$status" "$label" "$message" >> "$log_file"
}

desktop_notify() {
  local title="$1"
  local body="$2"
  local app_name="$3"
  local urgency="$4"
  local timeout_seconds="$5"
  local timeout_ms

  if ! command -v notify-send >/dev/null 2>&1; then
    return 1
  fi
  if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
    return 1
  fi

  timeout_ms=$((timeout_seconds * 1000))
  notify-send -a "$app_name" -u "$urgency" -t "$timeout_ms" "$title" "$body"
}

terminal_notify() {
  local title="$1"
  local body="$2"
  printf '%s: %s\n' "$title" "$body" >&2
}

emit_notification() {
  local title="$1"
  local body="$2"
  local app_name="$3"
  local urgency="$4"
  local timeout_seconds="$5"
  local fallback="$6"

  if [ "$fallback" = "silent" ]; then
    return 0
  fi

  if desktop_notify "$title" "$body" "$app_name" "$urgency" "$timeout_seconds"; then
    return 0
  fi

  terminal_notify "$title" "$body"
}

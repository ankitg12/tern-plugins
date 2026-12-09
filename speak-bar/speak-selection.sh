#!/usr/bin/env bash
set -euo pipefail

action="${1:-}"
pidfile="${2:-}"
speak_bin="${HOME}/tools/speak"

if [ -z "$action" ] || [ -z "$pidfile" ]; then
  echo "usage: speak-selection.sh <start|stop> <pidfile>" >&2
  exit 2
fi

stop_playback() {
  if [ -f "$pidfile" ]; then
    local pid
    pid="$(cat "$pidfile" 2>/dev/null || true)"
    rm -f "$pidfile"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      pkill -TERM -P "$pid" 2>/dev/null || true
      kill -TERM "$pid" 2>/dev/null || true
    fi
  fi
}

grab_text() {
  local txt=""
  # Prefer highlighted primary selection, then clipboard (Wayland first, then X11).
  if [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-paste >/dev/null 2>&1; then
    txt="$(timeout 1 wl-paste -p --no-newline 2>/dev/null || true)"
    if [ -z "${txt//[[:space:]]/}" ]; then
      txt="$(timeout 1 wl-paste --no-newline 2>/dev/null || true)"
    fi
  fi
  if [ -z "${txt//[[:space:]]/}" ] && [ -n "${DISPLAY:-}" ] && command -v xclip >/dev/null 2>&1; then
    txt="$(timeout 1 xclip -o -selection primary 2>/dev/null || true)"
    if [ -z "${txt//[[:space:]]/}" ]; then
      txt="$(timeout 1 xclip -o -selection clipboard 2>/dev/null || true)"
    fi
  fi
  printf '%s' "$txt"
}

case "$action" in
  stop)
    stop_playback
    ;;
  start)
    stop_playback
    if [ ! -x "$speak_bin" ]; then
      echo "missing executable: $speak_bin" >&2
      exit 127
    fi
    text="$(grab_text)"
    if [ -z "${text//[[:space:]]/}" ]; then
      exit 42
    fi
    mkdir -p "$(dirname "$pidfile")"
    printf '%s\n' "$text" | "$speak_bin" &
    child=$!
    printf '%s\n' "$child" > "$pidfile"
    trap 'stop_playback' TERM INT
    rc=0
    wait "$child" || rc=$?
    rm -f "$pidfile"
    exit "$rc"
    ;;
  *)
    echo "unknown action: $action" >&2
    exit 2
    ;;
esac

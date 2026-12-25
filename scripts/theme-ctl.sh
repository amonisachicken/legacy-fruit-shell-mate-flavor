#!/usr/bin/env bash
# Panel theme-toggle helper — thin wrapper around toggle-theme.sh.
#   theme-ctl.sh toggle   ← left click → light/dark switch
#   theme-ctl.sh status   ← debug / health
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

current_mode() {
  local theme
  theme="$(gsettings get org.mate.interface gtk-theme | tr -d "'")"
  case "$theme" in
    *Dark*) printf dark ;;
    *)      printf light ;;
  esac
}

case "${1:-}" in
  toggle)
    exec "$REPO_DIR/scripts/toggle-theme.sh"
    ;;
  status)
    printf 'mode=%s\n' "$(current_mode)"
    ;;
  *)
    die "用法：theme-ctl.sh toggle|status"
  ;;
esac

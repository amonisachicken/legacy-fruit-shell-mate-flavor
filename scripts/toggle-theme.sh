#!/usr/bin/env bash
# Switch between EasySur light/dark (themes, icons, panel; wallpaper unchanged).
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

CURRENT="$(gsettings get org.mate.interface gtk-theme | tr -d "'")"
case "$CURRENT" in
  *Dark*) MODE=light ;;
  *)      MODE=dark ;;
esac
log "切换到 $MODE 模式"

# Check if layout already has our fruit-toggle applet
object_ids="$(gsettings get org.mate.panel object-id-list)"
PANEL_HEALTHY=0
if echo "$object_ids" | grep -q 'fruit-toggle'; then
  PANEL_HEALTHY=1
fi

if [ "$PANEL_HEALTHY" -eq 1 ]; then
  log "面板插件列表正常，快速切换（不重启面板）"
  exec "$REPO_DIR/scripts/apply-mate.sh" --mode "$MODE" --no-restart
else
  log "面板布局可能需要重建，完整应用"
  exec "$REPO_DIR/scripts/apply-mate.sh" --mode "$MODE"
fi

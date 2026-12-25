#!/usr/bin/env bash
# Install project wallpapers (MIT, Blender renders). 6 free images.
# Installed but NOT set as default wallpaper.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DEST=/usr/share/backgrounds/legacy-fruit-shell
WALLPAPERS=(
  legacy-day.jpg
  legacy-night.jpg
  legacy-rose-day.jpg
  legacy-rose-night.jpg
  legacy-olive-day.jpg
  legacy-olive-night.jpg
)
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行：$0"
for f in "${WALLPAPERS[@]}"; do
  need_file "$REPO_DIR/assets/wallpapers/$f"
done

log "安装壁纸资产（6 张，仅安装不设定默认）-> $DEST"
run install -d "$DEST"
if [ "$DRY_RUN" -eq 0 ]; then
  for f in "${WALLPAPERS[@]}"; do
    install -m644 "$REPO_DIR/assets/wallpapers/$f" "$DEST/$f"
  done
fi
ok "壁纸安装完成"

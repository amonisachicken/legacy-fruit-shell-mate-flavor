#!/usr/bin/env bash
# Install fcitx5 input method framework and configuration.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

FCITX5_CONF="$CONFIG/fcitx5"
ENV_FILE="/etc/environment"
USER_ENV="$HOME/.config/environment.d/90-fcitx5.conf"

log "准备 fcitx5 环境变量"

# ─── /etc/environment (sudo) ──────────────────────────────────────
FCITX_KEYS=(
  'GTK_IM_MODULE=fcitx'
  'QT_IM_MODULE=fcitx'
  'XMODIFIERS=@im=fcitx'
  'SDL_IM_MODULE=fcitx'
)

if [ "$DRY_RUN" -eq 0 ]; then
  # Backup once
  if [ ! -f "$ENV_FILE.fruit-shell.bak" ]; then
    sudo cp -a "$ENV_FILE" "$ENV_FILE.fruit-shell.bak"
  fi
  for kv in "${FCITX_KEYS[@]}"; do
    key="${kv%%=*}"
    val="${kv#*=}"
    if grep -q "^${key}=" "$ENV_FILE" 2>/dev/null; then
      sudo sed -i "s|^${key}=.*|${key}=${val}|" "$ENV_FILE"
    else
      echo "${kv}" | sudo tee -a "$ENV_FILE" >/dev/null
    fi
  done

  # User-level environment.d (alternative, reads by pam_env / systemd-login)
  mkdir -p "$HOME/.config/environment.d"
  cat > "$USER_ENV" <<EOF
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
SDL_IM_MODULE=fcitx
EOF
fi

# ─── im-config ────────────────────────────────────────────────────
if command -v im-config >/dev/null 2>&1; then
  log "设置 im-config → fcitx5"
  run im-config -n fcitx5
fi

# ─── autostart ────────────────────────────────────────────────────
if [ "$DRY_RUN" -eq 0 ]; then
mkdir -p "$HOME/.config/autostart"
cat > "$HOME/.config/autostart/org.fcitx.Fcitx5.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Fcitx 5
Comment=Input Method Framework
Exec=fcitx5 -d --replace
NoDisplay=true
X-GNOME-Autostart-Phase=Applications
X-KDE-autostart-after=panel
X-GNOME-AutoRestart=true
OnlyShowIn=MATE;XFCE;GNOME;KDE;Cinnamon;Deepin;Pantheon;Budgie;LXQt;UKUI;Hyprland;Sway;Wayfire;Plasma;
StartupNotify=false
EOF
fi

# ─── profile & config ─────────────────────────────────────────────
DEST="$HOME/.config/fcitx5"
if [ -d "$DEST" ] && [ "$DRY_RUN" -eq 0 ]; then
  backup="$DEST/profile.backup.$(date +%Y%m%d-%H%M%S)"
  mv "$DEST/profile" "$backup" 2>/dev/null || true
fi

run install -d "$DEST/conf"
run install -m644 "$FCITX5_CONF/profile" "$DEST/profile"
for f in chttrans.conf classicui.conf notifications.conf pinyin.conf punctuation.conf; do
  run install -m644 "$FCITX5_CONF/conf/$f" "$DEST/conf/$f"
done

if [ "$DRY_RUN" -eq 0 ]; then
  # Restart fcitx5 silently
  fcitx5-remote -r 2>/dev/null || fcitx5 -d --replace >/dev/null 2>&1 &
  sleep 1
  if fcitx5-remote -n >/dev/null 2>&1; then
    ok "输入法框架运行中（$(fcitx5-remote -n)）"
  else
    warn "fcitx5 可能尚未就绪；请注销重试。"
  fi
fi

ok "fcitx5 配置就绪"

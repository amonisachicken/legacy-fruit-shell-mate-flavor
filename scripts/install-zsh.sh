#!/usr/bin/env bash
# install-zsh.sh — 维护用 zsh：安装 zsh + 插件，注入 ~/.zshrc，默认 shell 切到 zsh。
#
# 与项目 XFCE 线的 scripts/debian/install-shell.sh 对齐：
#   * 插件只启用 zsh-autosuggestions / zsh-syntax-highlighting
#   * 已有 ~/.zshrc 会先备份；其中若有 nvm 初始化块会被保留
#   * mate-terminal 默认 profile 不覆盖 shell（use-custom-command=false），
#     因此切完默认 shell 后终端新窗口就是 zsh
#
# 以桌面用户运行（内部按需 sudo），支持 --dry-run。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN

ZSH_SRC="$CONFIG/zsh/zshrc"
ZSH_BIN=/usr/bin/zsh
need_file "$ZSH_SRC"
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"
[ -z "${DISPLAY:-}" ] || : # 终端设置不强制需要 X

log "安装 zsh 与插件"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sudo apt-get install -y --no-install-recommends zsh zsh-autosuggestions zsh-syntax-highlighting"
else
  if ! sudo -n true 2>/dev/null; then
    if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
  fi
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    zsh zsh-autosuggestions zsh-syntax-highlighting
fi

log "注入 ~/.zshrc（已有文件先备份，保留 nvm 块）"
if [ "$DRY_RUN" -eq 0 ]; then
  nvm_block=""
  if [ -f "$HOME/.zshrc" ]; then
    cp -a "$HOME/.zshrc" "$HOME/.zshrc.bak.$(date +%Y%m%d-%H%M%S)"
    nvm_block="$(awk '/^# >>> nvm >>>$/{f=1} f{print} /^# <<< nvm <<<$/{f=0}' "$HOME/.zshrc" || true)"
  fi
  install -m644 "$ZSH_SRC" "$HOME/.zshrc"
  # 仓库 zshrc 已带 nvm 块；若旧文件里有不一样的 nvm 块，且新文件没有，则补上。
  if [ -n "$nvm_block" ] && ! grep -q '^# >>> nvm >>>$' "$HOME/.zshrc"; then
    printf '\n%s\n' "$nvm_block" >> "$HOME/.zshrc"
  fi
fi

log "确保 $ZSH_BIN 在 /etc/shells"
if [ "$DRY_RUN" -eq 0 ]; then
  if ! grep -qx "$ZSH_BIN" /etc/shells 2>/dev/null; then
    echo "$ZSH_BIN" | sudo tee -a /etc/shells >/dev/null
  fi
fi

CURRENT_SHELL="$(getent passwd "$USER" | cut -d: -f7)"
if [ "$CURRENT_SHELL" != "$ZSH_BIN" ]; then
  log "设置默认 shell：$CURRENT_SHELL -> $ZSH_BIN"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] sudo chsh -s $ZSH_BIN $USER"
  else
    sudo chsh -s "$ZSH_BIN" "$USER"
  fi
else
  ok "默认 shell 已是 $ZSH_BIN"
fi

# mate-terminal：不要把 shell 写死成自定义命令，让终端用登录用户的默认 shell（现在是 zsh）。
TP='org.mate.terminal.profile:/org/mate/terminal/profiles/default/'
if command -v gsettings >/dev/null 2>&1 && gsettings list-keys org.mate.terminal.profile >/dev/null 2>&1; then
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] gsettings set $TP use-custom-command false"
  else
    gsettings set "$TP" use-custom-command false 2>/dev/null || true
  fi
fi

if [ "$DRY_RUN" -eq 0 ]; then
  log "验收"
  zsh -lic 'echo "ZSH=$ZSH_VERSION"; print -r -- "PROMPT=$PROMPT"' 2>&1 | tail -3
  for p in /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
           /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
    [ -r "$p" ] && ok "插件存在：$p" || warn "缺少插件：$p"
  done
  ok "当前默认 shell：$(getent passwd "$USER" | cut -d: -f7)"
fi
ok "zsh 配置完成（新开的 mate-terminal 窗口/新登录即用 zsh）"

#!/usr/bin/env bash
# install-browser-policies.sh — 写入 Chromium/Chrome/Firefox 策略（主页/搜索/关闭 DoH）。
# 以桌面用户运行（内部按需 sudo），支持 --dry-run。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"

for f in chrome-policies.json chromium-policies.json firefox-policies.json; do
  need_file "$CONFIG/browsers/$f"
done

log "写入浏览器策略"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 写入 /etc/chromium/policies/managed/00-homepage.json"
  echo "    [dry-run] 写入 /etc/opt/chrome/policies/managed/00-homepage.json"
  echo "    [dry-run] 写入 /etc/firefox/policies/policies.json"
  exit 0
fi
if ! sudo -n true 2>/dev/null; then
  if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
fi
sudo install -d /etc/chromium/policies/managed /etc/opt/chrome/policies/managed /etc/firefox/policies
sudo install -Dm644 "$CONFIG/browsers/chromium-policies.json" /etc/chromium/policies/managed/00-homepage.json
sudo install -Dm644 "$CONFIG/browsers/chrome-policies.json" /etc/opt/chrome/policies/managed/00-homepage.json
sudo install -Dm644 "$CONFIG/browsers/firefox-policies.json" /etc/firefox/policies/policies.json
python3 -m json.tool /etc/chromium/policies/managed/00-homepage.json >/dev/null
python3 -m json.tool /etc/opt/chrome/policies/managed/00-homepage.json >/dev/null
python3 -m json.tool /etc/firefox/policies/policies.json >/dev/null
ok "浏览器策略已写入（重启浏览器生效）"

#!/usr/bin/env bash
# install-maple-font.sh — 安装 Maple Mono NF CN（SIL OFL 1.1）。
#
# 字体来源优先级：
#   1) --source <NF-CN 目录（含 .ttf）>
#   2) 本地缓存 cache/fonts/maple-mono
#   3) GitHub release v7.9 下载（MapleMono-NF-CN-unhinted.zip，解压到 cache/fonts/maple-mono）
#
# 默认只装 4 个核心字重（Regular/Bold/Italic/BoldItalic，约 74 MB）；
# --all 安装全部 16 个。已用 configs/fonts/maple-mono.sha256 校验可用文件。
# 以桌面用户运行（内部按需 sudo），支持 --dry-run。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
SRC=""
ALL=0
while [ $# -gt 0 ]; do
  case "$1" in
    --source) SRC="${2:-}"; shift ;;
    --all) ALL=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"

DEST=/usr/local/share/fonts/maple-mono
SHA_MANIFEST="$CONFIG/fonts/maple-mono.sha256"
CACHE_DIR="$REPO_DIR/cache/fonts/maple-mono"
ZIP_URL="https://github.com/subframe7536/maple-font/releases/download/v7.9/MapleMono-NF-CN-unhinted.zip"

if [ -z "$SRC" ] && [ -d "$CACHE_DIR" ]; then
  SRC="$CACHE_DIR"
fi

if [ -z "$SRC" ]; then
  [ "$DRY_RUN" -eq 1 ] && { echo "    [dry-run] 从 $ZIP_URL 下载并解压到 $CACHE_DIR"; exit 0; }
  log "下载 Maple Mono NF CN release（约 159 MB）"
  mkdir -p "$CACHE_DIR"
  zip="$CACHE_DIR/MapleMono-NF-CN-unhinted.zip"
  if [ ! -f "$zip" ]; then
    curl -fL --retry 3 --connect-timeout 20 -o "$zip.part" "$ZIP_URL" || die "下载失败：$ZIP_URL"
    mv "$zip.part" "$zip"
  fi
  log "解压 zip（python3 zipfile）"
  python3 - "$zip" "$CACHE_DIR" <<'PY'
import sys, zipfile, os
zip_path, dest = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(zip_path) as z:
    for n in z.namelist():
        if n.lower().endswith('.ttf'):
            target = os.path.join(dest, os.path.basename(n))
            with z.open(n) as src, open(target, 'wb') as out:
                out.write(src.read())
print('extracted')
PY
  rm -f "$zip"
  SRC="$CACHE_DIR"
fi

[ -d "$SRC" ] || die "找不到字体目录：$SRC"

core=(Regular Bold Italic BoldItalic)
files=()
if [ "$ALL" -eq 1 ]; then
  while IFS= read -r f; do files+=("$f"); done < <(find "$SRC" -maxdepth 1 -name '*.ttf' | sort)
else
  for w in "${core[@]}"; do
    for f in "$SRC"/*-"$w".ttf; do [ -f "$f" ] && files+=("$f"); done
  done
fi
[ "${#files[@]}" -gt 0 ] || die "$SRC 里找不到要安装的 .ttf（可加 --all 或检查 --source）"

# 校验（有 manifest 时）
if [ -f "$SHA_MANIFEST" ]; then
  okn=0; miss=0
  for f in "${files[@]}"; do
    base="$(basename "$f")"
    exp="$(awk -v b="./$base" '$2==b {print $1}' "$SHA_MANIFEST" | head -1)"
    if [ -n "$exp" ]; then
      act="$(sha256sum "$f" | awk '{print $1}')"
      if [ "$exp" = "$act" ]; then okn=$((okn+1)); else warn "SHA256 不匹配：$base"; miss=$((miss+1)); fi
    fi
  done
  [ "$miss" -eq 0 ] && ok "SHA256 校验通过（$okn 个）" || warn "有 $miss 个文件 SHA256 不匹配"
fi

log "安装 ${#files[@]} 个 Maple Mono NF CN 字体到 $DEST"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sudo install -d -m755 $DEST && install *.ttf"
  exit 0
fi
if ! sudo -n true 2>/dev/null; then
  if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
fi
sudo install -d -m755 "$DEST"
for f in "${files[@]}"; do
  sudo install -m644 "$f" "$DEST/$(basename "$f")"
done
fc-cache -f "$DEST" >/dev/null 2>&1 || true
ok "已安装：$(fc-list 2>/dev/null | grep -c 'Maple Mono NF CN') 个 face（fc-match: $(fc-match 'Maple Mono NF CN' 2>/dev/null)）"

#!/bin/bash
set -eu
BASE="$(cd "$(dirname "$0")" && pwd -P)"
SRC="$BASE/skills/feishu-dida-weekly"
TARGET="${CODEX_HOME:-$HOME/.codex}/skills/feishu-dida-weekly"
GUIDE="$BASE/Start.html"
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
umask 077
guide() {
  printf '%s\n' '请打开同目录的 Start.html 继续配置，或将 cloud-setup.md 附到你自己的 Codex 云端对话中。'
  if command -v open >/dev/null 2>&1; then open "$GUIDE" || true; fi
}
fail() { printf '%s\n' "$1" >&2; exit 1; }
for f in SKILL.md agents/openai.yaml; do
  [ -f "$SRC/$f" ] || fail '安装包不完整，请先解压。'
done
p="$(cat "$BASE/cloud-setup.md")"
s="$(cat "$SRC/SKILL.md")"
case "$p" in *"$s") ;; *) fail '安装文件版本不一致。';; esac
if [ "${1:-}" = "--check" ]; then
  printf '%s\n' '安装文件检查通过。本次未安装或联网。'
  exit 0
fi
if [ -e "$TARGET" ] || [ -L "$TARGET" ]; then
  for f in SKILL.md agents/openai.yaml; do
    cmp -s "$SRC/$f" "$TARGET/$f" || fail '保留已有版本。请打开 Start.html 点「升级云端规则」，在原对话继续。'
  done
  printf '%s\n' '相同技能已存在，未重复安装。若已开通，请回到原云端对话。'
else
  mkdir -p "$(dirname "$TARGET")"
  mkdir "$TARGET" || fail '无法创建个人技能目录。'
  mkdir "$TARGET/agents"
  cp "$SRC/agents/openai.yaml" "$TARGET/agents/openai.yaml"
  cp "$SRC/SKILL.md" "$TARGET/SKILL.md"
  printf '%s\n' '已安装个人 Codex 技能。'
fi
if ! command -v codex >/dev/null 2>&1 || ! codex --help 2>/dev/null | grep -q -- '--cloud'; then
  guide
  exit 0
fi
printf '%s\n' '正在启动 Codex 云端向导。请使用自己的账号，已有配置请在原对话继续。'
cd "${CODEX_HOME:-$HOME/.codex}"
codex --cloud "$p" || guide

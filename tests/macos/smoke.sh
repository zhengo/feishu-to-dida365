#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
mkdir -p build
lab="$(mktemp -d "$PWD/build/mac-test.XXXXXX")"
version="$(cat VERSION)"
dist="$lab/feishu-to-dida365-$version"
unzip -oq "dist/feishu-to-dida365-$version.zip" -d "$lab"
[ -x "$dist/Install-macOS.command" ] || { echo "Missing execute bit" >&2; exit 1; }
export CODEX_HOME="$lab/Personal Area"
export REF="$dist/cloud-setup.md"
export QA_LOG="$lab/attempts"
cat > "$lab/codex" <<'STUB'
#!/bin/bash
if [ "$1" = "--help" ]; then echo "--cloud"; exit 0; fi
if [[ "$#" == 2 && "$1" = "--cloud" && "$2" = "$(cat "$REF")" ]]; then echo pass >>"$QA_LOG"; else echo FAIL >>"$QA_LOG"; fi
STUB
chmod +x "$lab/codex"
export PATH="$lab:/usr/bin:/bin"
[ "$(command -v codex)" = "$lab/codex" ]
"$dist/Install-macOS.command" --check
[ ! -e "$CODEX_HOME" ]
"$dist/Install-macOS.command"
"$dist/Install-macOS.command"
t="$CODEX_HOME/skills/feishu-dida-weekly/SKILL.md"
cmp "$t" "$dist/skills/feishu-dida-weekly/SKILL.md"
echo TEST-CHANGE >>"$t"
if "$dist/Install-macOS.command"; then exit 1; fi
grep -q 'TEST-CHANGE' "$t"
[ "$(grep -c '^pass$' "$QA_LOG")" = 2 ]
echo 'PASS Bash simulated install, repeat, prompt and conflict'

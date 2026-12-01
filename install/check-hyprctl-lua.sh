#!/bin/bash
# Fail if a hyprctl call still uses pre-Lua syntax. Hyprland 0.55+ with a
# Lua config has no "keyword" IPC command (it answers "unknown request" and
# hyprctl exits 0), and "dispatch" only takes hl.dsp.* Lua expressions.
# Catches: hyprctl keyword ..., hyprctl dispatch <name> <args>,
# and --batch "dispatch <name> ..." items. Comment lines are skipped.
# Usage: check-hyprctl-lua.sh [repo-root]
set -euo pipefail

root="${1:-$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd -P)}"
cd "$root"

re_keyword='^[^#]*\bhyprctl\b[^|;&#]*\bkeyword\b'
re_dispatch='^[^#]*\bhyprctl\b[^|;&#]*\bdispatch\s+(?![\x27"]?hl\.)'
re_batch='^[^#]*"dispatch\s+(?!hl\.)[a-z]'

# grep -P takes one pattern, so join them. Exit 1 = no hits; 2 = grep error.
rc=0
hits=$(grep -rnIP --exclude-dir=.git --exclude-dir=.github --exclude='*.md' \
	--exclude=check-hyprctl-lua.sh \
	"($re_keyword)|($re_dispatch)|($re_batch)" .) || rc=$?

if ((rc > 1)); then
	echo "check-hyprctl-lua: grep failed (exit $rc)" >&2
	exit 2
fi
if [[ -n "$hits" ]]; then
	echo "Pre-Lua hyprctl syntax found (use hyprctl eval 'hl.config({...})' or hyprctl dispatch 'hl.dsp....'):" >&2
	echo "$hits" >&2
	exit 1
fi
echo "hyprctl calls: all Lua forms"

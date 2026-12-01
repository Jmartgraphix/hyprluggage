#!/bin/bash
# hyprctl helpers for Hyprland 0.55+ with a Lua config. Source this file.
# hyprctl exits 0 on "unknown request" and on most Lua errors, so the exit
# status can't be trusted: success is a reply of exactly "ok".

_hl_run() {
	local cmd=$1 code=$2 out
	out=$(hyprctl "$cmd" "$code" 2>&1) || true
	[[ "$out" == "ok" ]] && return 0
	printf 'hyprctl %s failed: %s\n  code: %s\n' "$cmd" "${out:-<no reply>}" "$code" >&2
	return 1
}

# hl_eval LUA      e.g. hl_eval 'hl.config({ misc = { disable_autoreload = true } })'
hl_eval() { _hl_run eval "$1"; }

# hl_dispatch EXPR e.g. hl_dispatch 'hl.dsp.exit()'
hl_dispatch() { _hl_run dispatch "$1"; }

# hl_str VALUE: VALUE as a double-quoted Lua string (for names, addresses).
hl_str() {
	local s=${1//\\/\\\\}
	s=${s//\"/\\\"}
	s=${s//$'\n'/\\n}
	printf '"%s"' "$s"
}

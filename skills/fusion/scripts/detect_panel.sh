#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/_lib.sh"
panel=""
if command -v claude >/dev/null 2>&1; then panel="opus5.5"; fi
if command -v codex >/dev/null 2>&1; then panel="${panel:+$panel,}gpt6.2-astra"; fi
[ -n "$panel" ] || { echo "No supported CLI is on PATH." >&2; exit 1; }
judge="${FUSION_JUDGE:-opus5.5}"
case "$judge" in opus5.5|gpt6.2-astra) ;; *) echo "Unsupported Fusion judge: $judge" >&2; exit 2;; esac
umask 077
run_dir="$(mktemp -d "${TMPDIR:-/tmp}/fusion-run.XXXXXX")"
printf 'PANEL=%s\nJUDGE=%s\nSYNTH=opus5.5\nSLUG=%s·judge:%s·synth:opus5.5\nRUN_DIR=%s\n' \
  "$panel" "$judge" "${panel//,/+}" "$judge" "$run_dir"
printf 'CLAUDE_MODEL=%s\nCODEX_MODEL=%s\n' \
  "${FUSION_CLAUDE_MODEL:-claude-opus-5-5}" "${CODEX_PANELIST_MODEL:-gpt-6.2-astra}"

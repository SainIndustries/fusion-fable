#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
root="$PWD"
d="$(mktemp -d)"
trap 'rm -rf "$d"' EXIT
mkdir -p "$d/bin" "$d/blind"
export SMOKE="$d"
printf 'Test only\n' > "$d/prompt.txt"

cat >"$d/bin/claude" <<'MOCK'
#!/usr/bin/env bash
printf '<%s>\n' "$@" >"$SMOKE/claude.args"
test -n "$(cat)"
printf '%s\n' '## Per-panelist assessment' '## Consensus' '## Contradictions' '## Discernment verdict'
MOCK
cat >"$d/bin/codex" <<'MOCK'
#!/usr/bin/env bash
printf '<%s>\n' "$@" >"$SMOKE/codex.args"
test -n "$(cat)"
while [ "$#" -gt 0 ]; do
  if [ "$1" = --output-last-message ]; then shift; printf 'astra answer\n' >"$1"; exit 0; fi
  shift
done
exit 1
MOCK
chmod +x "$d/bin/"*
export PATH="$d/bin:$PATH"
unset FUSION_VARIANT FUSION_CLAUDE_MODEL CODEX_PANELIST_MODEL FUSION_JUDGE JUDGE_MODEL
export TMPDIR="$d"

scripts="$root/skills/fusion/scripts"
detect="$(bash "$scripts/detect_panel.sh")"
grep -qx 'PANEL=opus5.5,gpt6.2-astra' <<<"$detect"
grep -qx 'JUDGE=opus5.5' <<<"$detect"
grep -qx 'SYNTH=opus5.5' <<<"$detect"
bash "$scripts/run_claude.sh" "$d/prompt.txt" "$d/opus.md"
bash "$scripts/run_codex.sh" "$d/prompt.txt" "$d/astra.md" low
grep -qx '<claude-opus-5-5>' "$d/claude.args"
grep -qx '<gpt-6.2-astra>' "$d/codex.args"
grep -qx '<read-only>' "$d/codex.args"
grep -qx '<--ephemeral>' "$d/codex.args"
grep -qx '<--strict-mcp-config>' "$d/claude.args"
grep -qx '<>' "$d/claude.args"
! grep -qiE 'dangerously|fable' "$d/"*.args
bash "$scripts/anonymize.sh" "$d/blind" "$d/opus.md" "$d/astra.md"
test -s "$d/blind/map.json"
bash "$scripts/run_judge.sh" "$d/prompt.txt" "$d/blind" "$d/judge.md"
grep -qx '## Discernment verdict' "$d/judge.md"
printf 'Fusion snapshot smoke passed.\n'

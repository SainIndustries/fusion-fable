#!/usr/bin/env bash
# Input-only reviews: send a caller-supplied public snapshot with no tools or retained session.
set -euo pipefail
umask 077
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/_lib.sh"
provider="${1:?usage: run_snapshot.sh claude|codex <prompt.txt> <output.md> [reasoning_effort]}"
prompt="$(cd "$(dirname "${2:?missing prompt file}")" && pwd)/$(basename "$2")"
output="$(cd "$(dirname "${3:?missing output file}")" && pwd)/$(basename "$3")"
effort="${4:-medium}"
scratch="$(mktemp -d "${TMPDIR:-/tmp}/fusion-public.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT
snapshot_timeout() {
  local seconds="$(fusion_default_timeout)"
  case "$seconds" in ''|*[!0-9]*|0) echo 'FUSION_TIMEOUT must be positive seconds.' >&2; return 2;; esac
  if command -v timeout >/dev/null 2>&1; then timeout "$seconds" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then gtimeout "$seconds" "$@"
  elif command -v perl >/dev/null 2>&1; then
    perl -e 'my $s=shift; my $pid=fork(); die "fork: $!" unless defined $pid; if(!$pid){exec @ARGV or exit 127}; $SIG{ALRM}=sub{kill "KILL",$pid; waitpid($pid,0); exit 124}; alarm $s; waitpid($pid,0); my $rc=$?; alarm 0; exit(($rc&127)?128+($rc&127):($rc>>8));' "$seconds" "$@"
  else echo 'A timeout utility or Perl is required for a bounded Fusion run.' >&2; return 127
  fi
}
status=0
case "$provider" in
  claude)
    model="${FUSION_CLAUDE_MODEL:-claude-opus-5-5}"
    (cd "$scratch" && snapshot_timeout claude --print \
      --model "$model" --tools "" --setting-sources "" --strict-mcp-config \
      --mcp-config '{"mcpServers":{}}' --disable-slash-commands \
      --no-session-persistence --permission-mode dontAsk < "$prompt") > "$scratch/answer" || status=$? ;;
  codex)
    model="${CODEX_PANELIST_MODEL:-gpt-6.2-astra}"
    snapshot_timeout codex -a never exec --ignore-user-config --ephemeral \
      --skip-git-repo-check --cd "$scratch" --sandbox read-only --disable shell_tool \
      --disable multi_agent --disable multi_agent_v2 --disable apps --disable plugins \
      --disable remote_plugin --disable memories -c 'web_search="disabled"' \
      -c "model_reasoning_effort=$effort" --model "$model" \
      --output-last-message "$scratch/answer" - < "$prompt" >/dev/null || status=$? ;;
  *) echo 'Expected provider claude or codex' >&2; exit 2 ;;
esac
if [ "$status" -ne 0 ]; then
  if [ "$status" -eq 124 ]; then echo "[Fusion input-only] $provider timed out." >&2
  else echo "[Fusion input-only] $provider failed (exit $status)." >&2; fi
  exit "$status"
fi
[ -s "$scratch/answer" ] || { echo "[Fusion input-only] $provider returned no answer." >&2; exit 1; }
cp "$scratch/answer" "$output"
printf '[Fusion input-only] %s (%s) completed\n' "$provider" "$model"

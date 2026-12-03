#!/usr/bin/env bash
# Usage: run_judge.sh <public_task_file> <answers_dir> <output_file> [effort] [judge]
set -euo pipefail
umask 077
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/_lib.sh"
task_file="${1:?missing task file}"
answers_dir="${2:?missing answers directory}"
output_file="${3:?missing output file}"
effort="${4:-high}"
judge="${5:-${FUSION_JUDGE:-opus5.5}}"
case "$judge" in
  opus5.5|opus4.8|fable5) provider=claude ;;
  gpt6.2-astra|gpt5.6|gpt5.5) provider=codex; export CODEX_PANELIST_MODEL="${JUDGE_MODEL:-gpt-6.2-astra}" ;;
  *) echo "Unsupported Fusion judge: $judge" >&2; exit 2 ;;
esac

shopt -s nullglob
answers=("$answers_dir"/panelist_*.md)
if [ ${#answers[@]} -eq 0 ]; then
  echo "[run_judge.sh] no panelist_*.md files in $answers_dir — nothing to judge." >&2
  exit 1
fi

scratch="$(mktemp -d "${TMPDIR:-/tmp}/fusion-judge.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT

# Copy the anonymized answers into the judge's sandbox so it can read (and, for code tasks, RUN) them.
cp "$answers_dir"/panelist_*.md "$scratch"/ 2>/dev/null || true

prompt_file="$scratch/judge_prompt.txt"
{
  cat <<'EOF'
You are the JUDGE in a panel pipeline. Several independent experts answered the SAME task below without
seeing each other's work. Your job is DISCERNMENT, not authorship: do not write the final answer — a
separate synthesizer will do that from your analysis. Be rigorous, skeptical, and decisive about what is
actually correct and well-supported versus what is plausible but weak.

The panelist answers are anonymized (Panelist A, B, ...). You do not know which model wrote which, and you
must not guess or favor any "style" — judge only on substance and evidence.

Use only the supplied evidence. Do not use tools, execute suggested code, or claim that you ran tests. Distinguish proposed validation from evidence of completed checks.

Produce a structured DISCERNMENT doc with exactly these sections:

## Per-panelist assessment
For each panelist (A, B, ...): its approach, what it gets right, where it's wrong/weak/unsupported, and the
quality of its evidence (ran code / cited a primary source / reasoned from memory). One tight paragraph each.

## Consensus
Claims the panelists independently agree on. Independent agreement is the highest-confidence signal — flag
it and note how many converged and whether by different routes.

## Contradictions
Direct disagreements on fact or recommendation. State the competing positions, who holds them, and
ADJUDICATE: which side has better evidence (ran the code, read the source)? If you can't resolve it, say so
and name exactly what would settle it. Never bury a real conflict.

## Partial coverage
Important sub-questions only some panelists engaged.

## Unique insights
Non-obvious, valuable points raised by exactly one panelist — preserve them even if off the majority view.

## Blind spots
What the panel as a whole missed or got wrong, including shared assumptions none questioned. Add one the
panel didn't name if you see it.

## Discernment verdict
The payload for the synthesizer: which specific claims are load-bearing AND well-supported (keep), which
are weak/contradicted (discard or hedge), and the recommended spine for the final answer. Be explicit and
prescriptive — this is what the synthesizer builds on.

=== THE TASK (verbatim) ===
EOF
  cat "$task_file"
  echo
  for f in "$scratch"/panelist_*.md; do
    label="$(basename "$f" .md | sed 's/^panelist_/Panelist /')"
    echo
    echo "=== ${label} ==="
    cat "$f"
    echo
  done
} > "$prompt_file"

if ! bash "$HERE/run_snapshot.sh" "$provider" "$prompt_file" "$output_file" "$effort"; then
  echo "[run_judge.sh] $judge judge unavailable; disclose the fallback." >&2
  exit 1
fi

# Validate the discernment actually has the required structure. A judge can return non-empty but off-task
# output — that must trigger the inline fallback, not be synthesized over. Require the load-bearing
# section headers.
missing=""
for h in "Per-panelist assessment" "Consensus" "Contradictions" "Discernment verdict"; do
  grep -qiF "$h" "$output_file" || missing="$missing \"$h\""
done
if [ -n "$missing" ]; then
  echo "[run_judge.sh] judge output missing required sections:${missing} — treating as failed; caller should do the discernment inline." >&2
  exit 1
fi
echo "[run_judge.sh] ok -> $output_file (judge=$judge, effort=$effort, panelists=${#answers[@]})"

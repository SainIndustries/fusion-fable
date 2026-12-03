#!/usr/bin/env bash
# Install only the current skill and standard entry point, without removing local additions.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
mkdir -p "$CLAUDE_DIR/skills/fusion" "$CLAUDE_DIR/commands"
for file in SKILL.md scripts/run_snapshot.sh scripts/detect_panel.sh scripts/run_claude.sh scripts/run_codex.sh scripts/run_judge.sh scripts/_lib.sh scripts/anonymize.sh scripts/codex_expert.sh references/judge_rubric.md references/panel.md references/persistent_experts.md; do
  install -d "$CLAUDE_DIR/skills/fusion/$(dirname "$file")"
  mode=644
  [[ "$file" != scripts/*.sh ]] || mode=755
  install -m "$mode" "$HERE/skills/fusion/$file" "$CLAUDE_DIR/skills/fusion/$file"
done
install -m 644 "$HERE/commands/fusion.md" "$CLAUDE_DIR/commands/fusion.md"
echo "Installed Fusion: Opus 5.5 + GPT-6.2 Astra. Use /fusion to launch the standard workflow."
echo "Restart Claude Code or reload skills before using the new version."
bash "$CLAUDE_DIR/skills/fusion/scripts/detect_panel.sh"

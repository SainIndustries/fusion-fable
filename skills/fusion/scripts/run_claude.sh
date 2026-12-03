#!/usr/bin/env bash
# Usage: run_claude.sh <public_prompt_file> <output_file> [model]
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -n "${3:-}" ]; then export FUSION_CLAUDE_MODEL="$3"; fi
exec bash "$here/run_snapshot.sh" claude "${1:?missing prompt}" "${2:?missing output}"

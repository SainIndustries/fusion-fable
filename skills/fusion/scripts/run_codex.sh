#!/usr/bin/env bash
# Usage: run_codex.sh <public_prompt_file> <output_file> [reasoning_effort]
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$here/run_snapshot.sh" codex "${1:?missing prompt}" "${2:?missing output}" "${3:-medium}"

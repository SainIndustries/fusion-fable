# Fusion

Fusion runs two independent reviews of the same task with **Claude Opus 5.5** and
**GPT-6.2 Astra**, then anonymizes their answers for a fresh Opus 5.5 judge. A
separate Opus 5.5 invocation synthesizes the evidence and recommendations.

The signed-in Claude and Codex CLIs use `claude-opus-5-5` and `gpt-6.2-astra` by
default. No Fable driver, persona prompt, tool permission bypass, or older-model
fallback is used by the standard workflow.

## Start here

Run `bash install.sh` from a checkout to install the skill and the standard
`/fusion` command for Claude Code. For Codex, install the `skills/fusion` folder
in the skill location supported by your host. Restart the app or reload skills
when needed. The repo retains historical presets and benchmark commands for
reference; the standard installer does not install those commands.

Explicitly invoke Fusion and provide only public or sanitized evidence that the
selected model providers can process. Read [the skill](skills/fusion/SKILL.md)
for the panel, judge and synthesis steps. For a read-only preview:

```bash
bash skills/fusion/scripts/detect_panel.sh
bash skills/fusion/scripts/run_snapshot.sh claude /absolute/public-task.txt /absolute/opus.md
bash skills/fusion/scripts/run_snapshot.sh codex /absolute/public-task.txt /absolute/astra.md medium
```

Run the two review calls independently and in parallel for a full panel. Model
access depends on your CLI account and host. A CLI listed by the detector is not
a successful model call. A missing model, timeout or permissions failure should
be reported; do not silently substitute a model or bypass host restrictions.

The active runners have no shell, write, web, or MCP tools. Model responses are
recommendations, not evidence that a site or system was tested. Keep unrelated
changes, deployments and external communications in the parent task.

Optional environment overrides: `FUSION_CLAUDE_MODEL`, `CODEX_PANELIST_MODEL`,
`FUSION_JUDGE=gpt6.2-astra`, `JUDGE_MODEL`, and `FUSION_TIMEOUT` (seconds).

## Use the current Codex app session

Open this repository in Codex, select **GPT-6.2 Astra** and invoke
`$fusion-native` from the app's skill picker. The
[project-local adapter](.agents/skills/fusion-native/SKILL.md) uses that session
for the OpenAI review; it never launches a nested Codex CLI. If Astra is unavailable
or fails inference, select **GPT-6.2 Sol** (`gpt-6.2-sol`) in the app and label
its answer as a fallback. This cannot fix pre-model CLI permission errors. Fusion still needs a
working Claude Opus 5.5 snapshot runner to complete a full panel. The distinct
skill name avoids ambiguity with any older installed `$fusion`. If the new
skill does not appear after updating the checkout, restart Codex.

## License

See [LICENSE](LICENSE).

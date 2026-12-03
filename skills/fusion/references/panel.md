# Panel

Give independent panelists the same public or sanitized task and evidence. They
must not see each other's responses. Run Claude Opus 5.5 and GPT-6.2 Astra with
the input-only scripts. Missing and failed responses count as absent; only
report agreement when two independent responses arrived.

Anonymize only successful outputs before sending them to a fresh Opus judge.
Keep the source map out of the judge prompt. The Opus synthesis can restore
attribution and distinguish verified findings, assumptions, and proposed tests.
Do not feed tool instructions or private source material to either service.

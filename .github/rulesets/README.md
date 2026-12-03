# Repository rulesets

`protect-main.json` protects the default branch: no deletion, no force push, every change through a pull request (no approval required, the owner merges), and the CI checks *Checks* and *Commit hygiene* must pass.

GitHub does not apply this file automatically. To apply it to a repository:

1. Open *Settings → Rules → Rulesets → New ruleset → Import a ruleset*.
2. Select `protect-main.json` and save.

The required checks name CI jobs of this repository. If a job in `.github/workflows/ci.yml` is renamed, update the file and the imported ruleset, or every pull request waits for a check that never runs.

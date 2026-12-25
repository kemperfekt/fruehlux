# Repository rulesets

`protect-main.json` protects the default branch: no deletion, no force push, every change through a pull request (no approval required, the owner merges), and the checks *Checks*, *Commit hygiene* and *Plan* must pass.

In this repository the same rules are set as a classic branch protection rule (*Settings → Branches*), including *Do not allow bypassing the above settings*. Change both together.

GitHub does not apply this file automatically. To apply it to a repository:

1. Open *Settings → Rules → Rulesets → New ruleset → Import a ruleset*.
2. Select `protect-main.json` and save.

The required checks name CI jobs of this repository. If such a job in `.github/workflows/` is renamed, update the file and the rule on GitHub, or every pull request waits for a check that never runs.

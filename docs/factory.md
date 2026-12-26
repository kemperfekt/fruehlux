# Shared building blocks

fruehlux uses the shared building blocks of the software factory. Since 2026-12-20 the factory lives in the private umbrella repository Attention-Matters (its ADR-0001 supersedes [ADR-0012](architecture/adr/0012-shared-building-blocks.md)); the reference implementations of the scripts in `tools/` and their tests stay in fruehlux. The column *Origin* names where a building block was first built. This list records where each one comes from and whether it still matches its origin. Check it before changing a building block listed here, and update it in the same pull request.

**Status:** *same* (identical to the origin), *adapted* (same principle, project-specific content), *diverging* (deliberately different).

| Building block | Files | Origin | Status | Reason for deviation |
| --- | --- | --- | --- | --- |
| No tool attribution, commit identity | `CLAUDE.md` (rules), `.claude/settings.json` | Klarflux | same | – |
| Public write guard (no open weaknesses in public places) | `CLAUDE.md` (hard rule), `SECURITY.md`, `tools/public_write_guard.py`, `tests/test_public_write_guard.py`, `.claude/settings.json` (hook) | fruehlux | same | – |
| Commit hygiene check | `tools/check_commit_hygiene.py`, `tests/test_commit_hygiene.py` | Klarflux | adapted | Docstring without a reference to a Klarflux principle; also accepts `fruehlux-bot` as co-author, which the copies in other projects do not need |
| Removal of tool attribution | `tools/strip_attribution.py`, `tests/test_strip_attribution.py`, `.github/workflows/strip-attribution.yml` | Klarflux | adapted | Docstring without a reference to a Klarflux principle; also removes the leading "requested by" header with a project thread link. To flow back to Klarflux. |
| Commit hygiene CI job | `.github/workflows/ci.yml`, job *Commit hygiene* | Klarflux | adapted | Hardened: the commit range is passed through an environment variable and checkout credentials are not persisted. To flow back to Klarflux when a Klarflux story touches its CI. |
| Pull request title check | `tools/check_pr_title.py`, `tests/test_pr_title.py`, CI job *Commit hygiene* | Klarflux | same | – |
| Working agreement and hard rules | `CLAUDE.md` | Klarflux | adapted | Hard rules and reading list are project-specific; the working agreement leaves out Klarflux-only items (hypotheses, changelog). |
| Keeping sessions small | `CLAUDE.md` | Klarflux, ADR-0016 | adapted | Wording derived from ADR-0016 §3.4; adds the rule for separate review sessions. |
| Delivery principles D1 and D2 | `CLAUDE.md` | Klarflux | adapted | Short form in `CLAUDE.md`; Klarflux keeps them in its principles document. |
| Workflow, Definition of Ready and Definition of Done | `CONTRIBUTING.md` | Klarflux | adapted | Ready includes approved ADRs and accepted running costs; Done includes create and destroy from code, the architecture overview entry and the walkthrough; automatic merge on green checks except for ADRs, running costs, destructive changes and reported risks; no changelog or versioning. |
| Single check entry point | `tools/check.sh` | fruehlux | – | New in fruehlux; local checks, pre-commit and CI call the same script. Also used in DogBot (Python checks instead of Terraform). Candidate for Klarflux. |
| Pinned, checksum-verified check tools | `tools/install_tools.sh`, `tools/install_terraform.sh`, `tools/tool-versions.env`, `requirements-checkov.txt` | fruehlux | – | New in fruehlux; binaries are downloaded only with a matching pinned SHA-256, Trivy without its GitHub Action. `install_terraform.sh` installs Terraform alone for the deploy workflows. Candidate for Klarflux once it scans infrastructure. |
| Local hooks | `.pre-commit-config.yaml` | Klarflux | adapted | Hooks call `tools/check.sh` instead of single tools; no personal data scan. |
| Quality goals | `docs/quality.md`, `CONTRIBUTING.md` (pull request line, Definition of Done) | ADR-0016 | – | New baseline item; the goals themselves are project-specific. |
| File-size check (300 lines) | `tools/check_file_size.py`, `tests/test_file_size.py`, `tools/check.sh` | Klarflux D1, ADR-0016 | adapted | Klarflux states the limit as a warning sign; here a check enforces it, with exceptions listed in the script. |
| Dependency updates | `.github/dependabot.yml`, `.github/workflows/dependabot-auto-merge.yml` | Klarflux, ADR-0016 | adapted | Ecosystems are project-specific: GitHub Actions, Terraform, devcontainer, Python test tools. Grouped weekly per ecosystem; patch and minor updates merge automatically on green checks, except Terraform, whose merge must start the apply on `main`. |
| Actions pinned to commit SHAs, minimal workflow permissions | `.github/workflows/*.yml`, `tools/check_action_pins.py`, `tests/test_action_pins.py`, `tools/check.sh` | ADR-0016 | – | New baseline item; `tools/check_action_pins.py` enforces the pins in CI. Checkouts do not persist credentials. |
| Branch protection ruleset | `.github/rulesets/protect-main.json` | Klarflux | adapted | Required checks use the fruehlux job names *Checks*, *Commit hygiene* and *Plan*; Klarflux keeps its ruleset only in the GitHub settings. |

## Other users

[DogBot](https://github.com/attentionmatters-dev/dogbot) uses the attribution rules, the commit hygiene check and CI job, the removal of tool attribution, the pull request title check, the single check entry point and the local hooks in the fruehlux form, and Klarflux's secret scan and Dependabot setup. It keeps its own list in `docs/factory.md`; a change to one of these blocks here is checked against that list too.

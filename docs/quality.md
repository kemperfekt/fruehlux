# Quality goals

What matters most in fruehlux, in priority order, and how each goal is checked ([ADR-0016](architecture/adr/0016-quality-baseline-across-projects.md)). A story names the goals it affects in its acceptance criteria; every pull request states them in the line `Quality goals: none | <IDs> checked`. A goal without an automated check is marked as a gap.

| ID | Goal | Scenario | Measure and threshold | Check |
| --- | --- | --- | --- | --- |
| Q1 | Security | A change adds a secret, an insecure resource, a vulnerable dependency or an unpinned action. | 0 failed Checkov policies and 0 Trivy findings of severity high or critical, without an accepted and documented exception; every third-party action pinned to a commit SHA. | CI job *Checks* (`tools/check.sh`) on every pull request. |
| Q2 | Reproducibility | The cluster is destroyed and rebuilt from `main`. | Create and destroy each run from one workflow without manual steps besides the owner's start; 0 drift between code and cloud. | Workflows *Terraform* and *Destroy cluster*. **Gap:** drift is not checked automatically until the nightly drift check (story 8). |
| Q3 | Running costs | A change adds or enlarges a paid resource. | Below 25 EUR a month at Hetzner and 5 USD at AWS; any new running cost is named in the pull request and waits for the owner's merge. | Budget alarms (e-mail). **Gap:** no check before merge; the alarm warns only after costs have accrued. |
| Q4 | Operability | The cluster or an application stops working. | The owner learns of an outage within 15 minutes and can restore service with the runbook alone. | **Gap:** no alert and no incident drill until stories 8 and 9; `docs/runbooks/cluster.md` covers setup only. |

## Standards

The goals follow the product quality model of ISO/IEC 25010:2023. This is an orientation, not a certification. The project page on attentionmatters.dev shows the goals in this mapping.

| Goal | ISO/IEC 25010 |
| --- | --- |
| Q1 Security | Security |
| Q2 Reproducibility | Flexibility (installability) |
| Q3 Running costs | Performance efficiency (resource utilisation) |
| Q4 Operability | Reliability (availability, recoverability) |

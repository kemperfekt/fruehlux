# Postmortem: applications down after the cluster rebuild (SOPS key mismatch)

**Date:** 2026-12-11
**Duration:** from 10:41 UTC, when the new server was ready, until Flux's first sync after 11:07 UTC (at most ten minutes later): about 30 minutes, inside a planned rebuild that started at 10:12 UTC
**Impact:** every public site and WuffChat served Traefik's default certificate (`NET::ERR_CERT_AUTHORITY_INVALID`) or nothing; no data was lost, no secret was exposed
**Format:** blameless; the question is why the process allowed the error, not who made it

## Summary

After the planned rebuild of `fruehlux-k3s`, the workflow *Encrypt secrets* encrypted the DogBot secret for the age key of the previous cluster instead of the new one. Flux could not decrypt it, so the Kustomization `apps` failed as a whole: no application, no `Certificate`, no Let's Encrypt certificate. A second run of the workflow with the right key fixed it.

## Timeline (UTC)

| Time | Event |
| --- | --- |
| 10:12 | *Destroy cluster* run, planned rebuild for the log retention of ADR-0021 |
| 10:15 | *Terraform* fails with an inconsistent result for the fixed addresses; fixed in PR #90 |
| 10:39 | *Terraform* creates the new server; cloud-init installs k3s and Flux and generates a new age key |
| 10:44 | The owner reads the new public key `age16fwcp…` from `/etc/fruehlux-age-recipient` (runbook step 4) |
| 10:45:23 | The owner reports the repository variable `SOPS_AGE_RECIPIENT` as set (step 5) |
| 10:45:31 | *Encrypt secrets* run 8 starts (step 6) |
| 10:47:03 | Run 8 encrypts for `age1h8fpe7…`, the key of the cluster of 2026-12-09; PR #91 merges automatically at 10:48 |
| ~10:55 | The owner sees the certificate error on attentionmatters.dev |
| 11:01 | Cluster state: `apps` reports `decryption failed`, no certificates, no DogBot pod |
| 11:02 | The run log of run 8 shows the old recipient; cause found |
| 11:04 | The owner saves the variable again; run 9 encrypts for `age16fwcp…`; PR #92 merges at 11:06:49 |
| after 11:07 | At its next sync (every ten minutes) Flux decrypts the secret; applications and certificates follow |

## Cause

**Direct cause:** run 8 read the old value of `SOPS_AGE_RECIPIENT`. Most likely the new value was not yet saved when the run started, eight seconds after the owner reported it as set. This cannot be confirmed: the change time of a variable is not visible to the sessions that analysed it.

**Underlying cause:** the design of ADR-0017 creates a new age key with every server and needs three manual steps to bring the public key to CI (read it over SSH, type it into a variable, start a workflow). Nothing checks that the key used for encryption belongs to the running cluster. A copy step by hand, on a phone, under time pressure, will sooner or later carry a wrong or stale value.

**Contributing factors:**

- *Encrypt secrets* succeeds with any valid key and cannot know the cluster's key.
- The bot pull request merges on green CI, and CI does not check which key the files are encrypted for.
- No alert on a failing Flux Kustomization yet (story 8); the failure was noticed in a browser.
- One failing secret blocks the whole Kustomization `apps`, including sites that need no secret.

## What went well

- SOPS failed closed: nothing was deployed with a wrong or empty secret.
- The workflow logs the recipient it used, which made the diagnosis take minutes.
- Recovery needed only a second workflow run; no manual change in the cluster.

## Actions

| Action | Where | State |
| --- | --- | --- |
| Remove the manual key steps from the rebuild: one platform key, installed by the pipeline | ADR-0028 | proposed |
| Apply job checks after a rebuild that Flux decrypts and all Kustomizations are `Ready` | ADR-0028 | proposed |
| Alert on a failing Flux Kustomization | story 8 | planned |
| Decide whether sites without secrets should be split from `apps` so one secret cannot block them | target discussion on automated delivery | open |

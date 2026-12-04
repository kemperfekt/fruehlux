# Architecture overview

A short entry for each building block of the platform: what it is for, why it was chosen, and what to watch out for. Each story adds or updates the entries for the building blocks it introduces ([ADR-0013](../content/adr/0013-owner-as-architect-agentic-delivery.md)). Details live in the ADRs and the German blog posts.

## Terraform

- **Purpose:** describes cloud resources as code, so that they can be created, changed and destroyed reproducibly.
- **Why:** widely used, one tool for AWS and Hetzner; the alternative of clicking resources together cannot be reviewed or repeated.
- **Strengths and weaknesses:** a plan shows changes before they happen; the state file is a single source of truth that must be protected.
- **What goes wrong:** drift through manual changes, or a broken state; noticed as unexpected differences in `terraform plan`.

## Terraform state in S3

- **Purpose:** stores what Terraform has created outside the repository and outside any single machine.
- **Why:** state must never be committed (contains resource details) and must be shared between local runs and CI ([ADR-0003](../content/adr/0003-terraform-remote-state-management.md), [ADR-0011](../content/adr/0011-s3-native-state-locking.md)).
- **Strengths and weaknesses:** versioned and encrypted; depends on AWS even for Hetzner resources.
- **What goes wrong:** two runs at the same time corrupt the state; prevented by locking, noticed as a lock error.

## CI on GitHub Actions

- **Purpose:** runs the same checks on every pull request and is the binding control before anything reaches `main`.
- **Why:** lives next to the code, no extra service; the alternative of local checks only depends on discipline and does not run in cloud sessions.
- **Strengths and weaknesses:** every change is checked the same way; a check that is missing lets errors through silently.
- **What goes wrong:** a failing or flaky check blocks merging; visible as a red check on the pull request.

---
title: "ADR-0011: Use S3 native state locking instead of DynamoDB"
date: 2026-12-02
status: Accepted
---

# ADR-0011 – Use S3 native state locking instead of DynamoDB

**Status:** Accepted
**Date:** 2026-12-02
**Author:** kemperfekt
**Supersedes:** ADR-0003 (locking part only)

---

## 1. Context

ADR-0003 decided on a remote backend in S3 with a DynamoDB table for state locking. The implementation (`backend.tf`) uses the S3 bucket without DynamoDB, and no locking is configured. Terraform 1.10 and later can lock state in S3 itself through a lock file (`use_lockfile`), which makes the DynamoDB table unnecessary; HashiCorp has deprecated DynamoDB-based locking.

---

## 2. Options Considered

### Option A – DynamoDB table as in ADR-0003
Works, but adds a resource, IAM permissions and a deprecated mechanism.

### Option B – S3 native locking
Set `use_lockfile = true` in the backend and grant the IAM permissions for the lock file. No extra resource.

### Option C – No locking
Current state. Concurrent runs, for example from CI and a local session, can corrupt the state.

---

## 3. Decision

**Chosen option:** Option B – S3 native locking

The S3 backend with versioning and encryption from ADR-0003 stays. Locking uses the S3 lock file. The minimum Terraform version is pinned accordingly.

---

## 4. Consequences

**Positive:**
- Concurrent runs are blocked without extra infrastructure.
- Code and ADRs describe the same setup again.

**Negative / Trade-offs:**
- Requires Terraform 1.10 or later everywhere, including CI.

**Risks:**
- A stale lock after an aborted run must be released manually (`terraform force-unlock`); the runbook documents this.

---

## 5. References

- ADR-0003 (partly superseded)
- Terraform S3 backend documentation: https://developer.hashicorp.com/terraform/language/backend/s3

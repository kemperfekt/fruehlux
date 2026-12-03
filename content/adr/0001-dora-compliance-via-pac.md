---
title: "ADR 0001: DORA Compliance via Policy-as-Code"
date: 2026-02-11
tags: ["Architecture", "DORA", "Compliance", "PaC"]
---

# ADR 0001: DORA Compliance via Policy-as-Code

## Status
Superseded by ADR-0008

## Context (Requirement / User Story)
As part of the **DORA regulation** (Digital Operational Resilience Act), fruehlux is obligated to establish an ICT risk management framework that extends beyond purely manual review processes.
* **Problem:** Manual security audits are prone to error and are not scalable.
* **Goal:** Establish "Compliance-by-Design" for all cloud resources.

## Decision
We will implement **Policy-as-Code (PaC)** as an integral component of the CI/CD pipeline. Every infrastructure change will be automatically validated against a set of rules before it is provisioned.

## Implementation Concept (Notebook-Style)
Validation is performed through static analysis of the IaC templates (Terraform/OpenTofu).

### Example Logic for an S3 Bucket:
```yaml
# This policy will later be enforced by our runner (Checkov/OPA):
check: "CKV_AWS_18"
resource: "aws_s3_bucket"
policy: "Ensure the S3 bucket has access logging enabled"
rationale: "DORA Art. 12 requires comprehensive logging of access to critical data."

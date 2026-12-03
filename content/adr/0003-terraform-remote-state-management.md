---
title: "ADR 0003: Terraform Remote State Management"
date: 2026-02-14
tags: ["Infrastructure", "Terraform", "AWS", "State"]
---

# ADR 0003: Terraform Remote State Management

## Status
Accepted; state locking superseded by ADR-0011

## Context (Requirement / User Story)
By default, Terraform stores its state file locally. In a CI/CD-driven environment like this project, local state storage is insufficient.
* **Problem:** Local state prevents collaboration (e.g., between Codespaces and GitHub Actions) and is prone to loss or corruption.
* **Goal:** Establish a professional, centralized, and secure state management system.

## Decision
We will implement a **Remote Backend** using AWS services to manage the Terraform state. This ensures that the infrastructure's "source of truth" is always accessible and protected.

## Implementation Concept (Notebook-Style)
The setup relies on two core AWS components to ensure data integrity and safety.

### 1. State Storage (S3):
We use an S3 bucket with **Versioning** enabled. Every change to the state file creates a new version, allowing for easy recovery in case of accidental corruption.

### 2. State Locking (DynamoDB):
To prevent "Race Conditions" (where two processes try to change infrastructure at the same time), we use a DynamoDB table.
```hcl
# The backend configuration to be used in our Terraform files:
terraform {
  backend "s3" {
    bucket         = "fruehlux-terraform-state"
    key            = "prod/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}

Consequences
• Positive: Reliable state management; enables automated deployments via GitHub Actions; provides a "Safety Net" through versioning and locking.
• Negative: Requires a one-time manual "Bootstrap" process to create the S3 bucket and DynamoDB table before Terraform can use them as a backend.
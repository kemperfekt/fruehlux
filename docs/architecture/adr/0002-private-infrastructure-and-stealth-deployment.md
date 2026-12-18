---
title: "ADR 0002: Private Infrastructure and Stealth Deployment"
date: 2026-02-14
tags: ["Architecture", "Security", "Privacy", "AWS"]
---

# ADR 0002: Private Infrastructure and Stealth Deployment

## Status
Superseded by ADR-0008

## Context
fruehlux is a learning project. It should become publicly visible only once the state reached is significant enough. Public repositories and standard hosting (e.g., GitHub Pages) would expose unfinished work to search engines and third parties from the first commit.

## Decision
We move to a "Stealth-First" architecture:
1. **Repository:** Transition from public to private to hide source code and commit history.
2. **Hosting:** Migrate to a professional AWS stack (S3/CloudFront).
3. **Access Control:** Enforce a security perimeter (Basic Auth via CloudFront Functions) to ensure the site is only visible to authorized stakeholders.

## Consequences
* **Positive:** Complete control over project exposure until the project is ready to be public; alignment with high-security standards.
* **Negative:** Increased architectural complexity; management of AWS costs and IAM permissions.
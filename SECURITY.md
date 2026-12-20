# Security policy

## Supported versions

Only the current state of `main` is supported. There are no maintained release branches.

## Reporting a vulnerability

Please do not open a public issue for a vulnerability. Report it privately through GitHub's private vulnerability reporting: on the repository's **Security** tab, choose **Report a vulnerability**.

Include what is affected (file, workflow, setting or running service), how to reproduce it and the possible impact. Do not include credentials.

fruehlux is maintained by one person. Reports are acknowledged within seven days where possible; fixes are made through a normal pull request, and the advisory is published once the fix is on `main`.

## Open risks found by the maintainer

The same rule applies to the maintainer and to the tools working for the owner: an open, unmitigated weakness with a concrete attack path is never written into a public issue, pull request, commit, comment or file. It is tracked privately, and the public threat model (`docs/architecture/threat-model.md`) names it only as "open risk, tracked privately". The hook `tools/public_write_guard.py` holds public writes with security terms for a human decision.

## Scope

In scope: the code, workflows and configuration in this repository and the platform it builds. Out of scope: the applications running on the platform; they have their own repositories and policies.

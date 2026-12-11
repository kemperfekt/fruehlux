---
title: "ADR-0020: Landing pages for the brand domains from one repository"
date: 2026-12-10
status: Accepted
---

# ADR-0020 – Landing pages for the brand domains from one repository

**Status:** Accepted (owner merge of PR #64, 2026-12-10; renumbered from 0019, which was taken twice)
**Date:** 2026-12-10
**Author:** kemperfekt

---

## 1. Context

The owner's umbrella brand Attention Matters now has a brand core and a design system: one logo family, design tokens and a landing page template (kemperfekt/Attention-Matters, `docs/brand/`). Several domains need a landing page in that design, starting with `attentionmatters.dev`, then `klarflux.de` and `halokline.de`. They are static: a few pages, no forms, no cookies, no backend.

ADR-0018 expects these sites to be "each built in its own repository" and to live in "one folder per site" under `apps/`. It was written before the design system existed. Built that way, every landing page would carry its own copy of the theme, its own build and image pipeline and its own update workflow in this repository, for pages that change rarely and share almost everything.

Constraints: everything in the cluster comes from Git through Flux (ADR-0017); sites from other repositories arrive as images (ADR-0018); the brand repository is private; the server has 4 GB RAM.

Not in scope: `fruehlux.de` stays in this repository with its blog (story 7) and may adopt the shared theme later; `wuffchat.de` is served by the DogBot project (issue #59).

---

## 2. Options Considered

### Option A – One public repository for all landing pages
A new public repository `kemperfekt/sites` holds one Hugo project per domain and one shared theme built from the design system. Its CI builds one small static web server image with all sites and publishes it to `ghcr.io/kemperfekt/sites`. This repository runs it once, with one `Ingress` per host name.
Pros: one theme, one pipeline, one image, one update workflow; a new landing page is a folder there and a host name here; a public image needs no registry token. Cons: one broken build blocks all sites; deviates from "one site, one folder" in ADR-0018.

### Option B – One repository per site (as in ADR-0018)
Pros: sites fully independent. Cons: three to five copies of theme, CI, image and update workflow; theme changes have to be repeated everywhere.

### Option C – Sites inside this repository
Pros: no new repository, no image. Cons: mixes brand content into the platform repository and needs a content-serving pod built here; contradicts the split "other projects build, fruehlux runs".

---

## 3. Decision

**Chosen option:** Option A – one public repository for all landing pages (proposed; chosen by the owner on 2026-12-10, pending approval of this ADR).

Details:

- **Repository:** `kemperfekt/sites`, public. Hugo (the same tool as this site), one project per domain under `sites/<domain>/`, shared theme under `themes/attention-matters/`, fonts self-hosted, no external requests.
- **Image:** one unprivileged static web server image that serves each site by host name, tag scheme as for DogBot (`main-<YYYYMMDDHHMMSS>-<short sha>`).
- **Here:** one folder `apps/sites/` with one Deployment, one Service and one `Ingress` per host name, plus the redirect `attentionmatters.de` → `attentionmatters.dev` from ADR-0018. This is the deviation from "one site, one folder": the folder is per image, not per domain.
- **Updates:** the scheduled update workflow from ADR-0017 is generalised to a second image, as ADR-0018 announced for the second site.
- **Security headers:** as for every route (ADR-0018); the sites need no script or style from other origins, so their Content-Security-Policy can be strict.

---

## 4. Consequences

**Positive:**
- A new landing page is a folder in `kemperfekt/sites` and a host name here.
- The design system lives in one theme; a brand change reaches all sites with one release.
- No registry token for this image.

**Negative / Trade-offs:**
- One image for several domains: a failed build or a broken release affects all landing pages at once. Rollback is one tag in Git.
- One more repository with its own CI to maintain.

**Risks:**
- A public repository exposes everything in it. Only public site content belongs there; brand work in progress stays in the private brand repository.
- Running costs: none added; one more pod with a few megabytes of memory.

---

## 5. References

- ADR-0017 – GitOps with Flux and SOPS
- ADR-0018 – Public entry with a fixed IP, Traefik and cert-manager
- kemperfekt/Attention-Matters, `docs/brand/` – brand core and design system
- Issue #59 – wuffchat.de and the redirect for attentionmatters.de

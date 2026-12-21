---
title: "ADR-0022: The blog moves to kemperfekt/sites as the journal on attentionmatters.dev"
date: 2026-12-10
status: Accepted
---

# ADR-0022 – The blog moves to kemperfekt/sites as the journal on attentionmatters.dev

**Status:** Accepted (merged by the owner on 2026-12-10)
**Date:** 2026-12-10
**Author:** kemperfekt

Supersedes the "Not in scope" note on `fruehlux.de` in ADR-0020. The rest of ADR-0020 stays.

---

## 1. Context

ADR-0020 kept `fruehlux.de` and its blog in this repository (story 7). Since then the blog has started to cover more than the platform: posts on DogBot sit next to posts on fruehlux, and klarflux and halokline will follow. The owner wants one journal for all projects on `attentionmatters.dev`, in the shared design, where each post belongs to a project.

This repository does not render the blog yet: `hugo.toml` points to an empty content folder and `fruehlux.de` serves an empty page. The posts are Markdown files under `content/posts/` with their publication date in the front matter, plus one image under `static/images/`.

---

## 2. Options Considered

### Option A – Blog stays here, own image
This repository builds `fruehlux.de` with a copy of the shared theme and its own image pipeline. The journal on `attentionmatters.dev` links to it. Two copies of the theme drift apart, and a second build pipeline has to be kept up.

### Option B – Blog moves to kemperfekt/sites
The posts move to `kemperfekt/sites` and are rendered as the journal of `attentionmatters.dev`, in the shared theme and image. `fruehlux.de` becomes a project page in the same repository. One theme, one pipeline, and the journal, the project pages and their teasers come from one build.

---

## 3. Decision

**Chosen option:** Option B – Blog moves to kemperfekt/sites (owner, 2026-12-10).

- Only the posts since the realignment (December 2026) move. The posts from February 2026 belong to the earlier, abandoned scope (AWS, DORA) and stay in `content/posts/` as an archive (owner, 2026-12-10).
- Posts keep their file names, publication dates and text. Their Git history stays in this repository; in `kemperfekt/sites` it starts with the move.
- Each post names its project in the front matter (`project: fruehlux | klarflux | halokline | WuffChat`). The journal lists all posts as one stream; each project page lists its own.
- The posts stay German and are marked `lang="de"` on an otherwise English site.
- Before the move, every post is read once for personal data, as the pages of `kemperfekt/sites` allow only what the owner approved.
- `fruehlux.de`, `klarflux.de` and `halokline.de` get their host rules and TLS hosts in `apps/sites/ingress.yaml`, with certificates from Let's Encrypt production straight away, as the staging run for `attentionmatters.dev` proved the setup.
- The moved posts and their image leave this repository; README and docs point to the journal. ADRs and learning notes stay here.

---

## 4. Consequences

**Positive:**
- One theme and one image for all public pages; the blog gets the shared design.
- Posts from all projects form one stream, filterable by project.

**Negative:**
- New posts are written in `kemperfekt/sites`, not next to the code they describe.
- The blog's Git history is split between two repositories.

**Risks:**
- None beyond the above; all posts were read for personal data before the move, none was found.

---

## 5. Links

- ADR-0020 – Landing pages for the brand domains from one repository
- Issue #63 – Landing pages for the brand domains
- Issue #72 – Try a message queue for the project news stream (later)

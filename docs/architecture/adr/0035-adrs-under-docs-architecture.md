---
title: "ADR-0035: Keep ADRs under docs/architecture/adr"
date: 2026-12-18
status: Accepted
---

# ADR-0035 – Keep ADRs under docs/architecture/adr

**Status:** Accepted (merged by the owner on 2026-12-18)  
**Date:** 2026-12-18  
**Author:** kemperfekt

---

## 1. Context

ADRs live in `content/adr/` because the Hugo blog used to publish them. Since ADR-0022 the blog lives in kemperfekt/sites; `hugo.toml` in this repository points to an empty content folder, and no build reads `content/adr/` any more. The location is a leftover of a tool that has moved away.

The owner is introducing one documentation standard for all projects (fruehlux, dogbot/WuffChat, klarflux), kept in kemperfekt/Attention-Matters and based on the documentation standard of klarflux: Diátaxis, arc42 in a light form, ADRs, a documentation map and a link check. It puts ADRs in `docs/architecture/adr/` and allows no project-specific locations, so that a project dossier can later be generated from the same paths in every repository. Tools that publish documents read from the standard locations; they do not decide where a source lives.

Moving the files changes relative links in four accepted ADRs (0012, 0013, 0028, 0029). The ADR process says accepted ADRs are never rewritten.

---

## 2. Options Considered

### Option A – Keep `content/adr/` as a documented exception
No change now. The repository keeps a location that no tool needs, and the cross-project standard carries an exception for this one project.

### Option B – Move ADRs to `docs/architecture/adr/` *(recommended)*
One location in every project. All links are rewritten mechanically; the content of accepted ADRs stays unchanged. A test run on a copy of the repository moved all ADRs, rewrote the links in 13 files and found 0 broken relative links before and after.

---

## 3. Decision

**Chosen option:** Option B – ADRs live in `docs/architecture/adr/`, together with the template and the ADR process.

- **Link-only edits:** rewriting a relative link path in an accepted ADR because its target moved is not a change of the decision. It is allowed without superseding the ADR. The wording, the decision and the status stay unchanged.
- **References:** CLAUDE.md, CONTRIBUTING.md, README and the ADR process name the new location.
- **Archive:** the German briefings under `content/learning/` are records and keep their original wording.
- **Order:** the move runs in its own pull request after the open pull requests that add or change ADRs (#121) are merged, so that no work in progress conflicts with the rename.

---

## 4. Consequences

**Positive:**
- One location for ADRs across all projects; the dossier and the link check work without exceptions.
- `content/` holds only what is left of the blog archive.

**Negative / Trade-offs:**
- A one-time rename of 35 files; open branches that touch ADRs must be rebased.
- Links from other repositories to `content/adr/…` on GitHub stop working. Known today: four links in kemperfekt/sites (journal post of 2026-12-04, German and English) and kemperfekt/dogbot (`docs/quality.md`, `docs/factory.md`). They are updated in those repositories right after the move.

**Risks:**
- A link that the rewrite misses: noticed by the link check of the documentation standard, which fruehlux adopts in a later step; until then, the test run above.

---

## 5. References

- ADR-0013 (owner as architect), ADR-0022 (blog moves to kemperfekt/sites)
- Documentation standard in kemperfekt/Attention-Matters (proposed)

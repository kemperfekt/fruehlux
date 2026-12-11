---
title: "ADR-0026: attentionmatters.dev in German and English, English translated when a pull request is ready"
date: 2026-12-11
status: Proposed
---

# ADR-0026 – attentionmatters.dev in German and English, English translated when a pull request is ready

**Status:** Proposed
**Date:** 2026-12-11
**Author:** kemperfekt

Extends ADR-0020, ADR-0022 and ADR-0024. Number 0025 is reserved for the decision on how sites triggers the image update.

---

## 1. Context

The pages on `attentionmatters.dev` are in English, the journal posts in German. About 95 % of the audience is in Germany. The owner wants German as the language he writes in and English as a generated second language: visitors whose browser prefers German get German, everyone else English, and a switch lets anyone change.

The translation is to be produced by an LLM as part of the release, not while writing, so drafts that are still changing are not translated. It must stay simple: few moving parts, easy to maintain for content and structure.

Constraints: the pages run no scripts (the Content-Security-Policy has no `script-src`), set no cookies and make no external requests (sites `CLAUDE.md`); they are not indexed (`noindex`). The image is built from Git alone. The legal texts are maintained in kemperfekt/Attention-Matters, German binding, English by hand. Journal pull requests stay drafts until the owner has approved the text; with the owner's approval they become ready and merge automatically.

---

## 2. Options Considered

### Where the language is chosen

**A1 – nginx in the sites image.** A request without a language prefix (`/`, `/fruehlux/`, old links, the project-domain redirects of ADR-0024) gets a 302 to `/de/…` if the first language in `Accept-Language` is German, otherwise to `/en/…`, with `Vary: Accept-Language`. No change to Traefik, no script, no cookie.

**A2 – Traefik middleware.** Same rule at the edge. Needs a plugin or a custom middleware in fruehlux for a concern of one site. Rejected.

**A3 – JavaScript on the page.** Blocked by the CSP and adds a script to every page. Rejected.

### When the English text is produced

**B1 – In the pull request, when it becomes ready.** A workflow in sites runs when a pull request is marked ready for review (and on later pushes to a ready pull request). It translates the German files whose source changed and commits the English files to the same branch. With the merge, both languages go live together.
Pros: the translation is in Git, reviewable and correctable by hand; the image build stays deterministic and does not depend on the LLM; drafts are not translated. Cons: needs a token that may push to the branch, because commits pushed with the workflow's own token do not start the checks again.

**B2 – In the image build on `main`.** The Dockerfile or the image workflow translates before Hugo runs.
Pros: closest to "at release". Cons: the English text is not in Git and cannot be corrected except through override files; every build calls the LLM or needs a cache; an LLM failure blocks the deploy. Rejected.

**B3 – While writing (in the authoring session).** Rejected by the owner: drafts change, and the translation should not be part of writing.

---

## 3. Decision

**Chosen options:** A1 and B1. The owner chose B1 on 2026-12-11.

**Structure.** Hugo multilingual mode with German as the default language. Both languages live under a prefix: `/de/…` and `/en/…`. `content/de/` is the source; `content/en/` is written by the translation job. Pages with the same path are linked as translations by Hugo. Fixed template strings (menu, section labels, tile texts) move into `i18n/de.toml` and `i18n/en.toml`. The header gets a plain "DE | EN" link to the same page in the other language.

**Translation job.** A small script in sites (`tools/translate.py`) calls the OpenAI API (ADR-008 in kemperfekt/dogbot; a model of the gpt-5.4-mini class, set in one place). For each German file it computes a hash of the source; the English file records it in its front matter (`sourceHash`). Only files whose hash differs are translated. A glossary in the repository fixes names that are never translated (fruehlux, klarflux, halokline, WuffChat). Front matter keys are kept; only text values and the body are translated. A hand correction of an English file stays until the German source changes again.

**Exceptions.** Imprint and privacy policy are not machine-translated; the reviewed German and English texts from kemperfekt/Attention-Matters stay as they are, mapped to `/de/impressum/`, `/de/datenschutz/`, `/en/imprint/`, `/en/privacy/`.

**Existing texts.** The journal is already German. The English home page and project pages are translated into German once; the owner approves each German text, as for every page text.

**Secrets.** `OPENAI_API_KEY` (own key, own OpenAI project) and a push token with `contents: write` on kemperfekt/sites only, both as repository secrets in sites. The token is the same kind as the one ADR-0025 needs; if ADR-0025 decides for a GitHub App, this job uses it too.

---

## 4. Consequences

**Positive:**
- The owner writes only in German; English follows automatically at release.
- Both languages are in Git; the image is still built from Git alone and does not call an LLM.
- No script, no cookie, no change to the privacy policy, no change to Traefik.
- Existing links and the project-domain redirects keep working through the language redirect.

**Negative / Trade-offs:**
- URLs change from `/…` to `/de/…` and `/en/…`; old links work through a 302, not directly.
- Two new secrets in sites and one more workflow.
- The English text is machine-made and goes live without a separate review unless the owner reads it in the pull request.

**Risks:**
- A wrong or odd translation goes live. Noticed by reading the pull request diff; fixed by editing the English file.
- The LLM call fails or the key is missing: the translation workflow fails and the pull request does not merge automatically. The deploy of what is already live is not affected.
- Running costs: a few cents per post; the one-time translation of the whole site is estimated well below one euro (estimate from the measured WuffChat costs, not calculated).
- A workflow with secrets on pull requests: secrets are only given to pull requests from branches of this repository, not from forks.

---

## 5. References

- ADR-0020 – Landing pages for the brand domains from one repository
- ADR-0022 – The blog moves to kemperfekt/sites as the journal on attentionmatters.dev
- ADR-0024 – Project pages under attentionmatters.dev
- ADR-008 in kemperfekt/dogbot – OpenAI as runtime model
- Hugo multilingual mode: https://gohugo.io/content-management/multilingual/

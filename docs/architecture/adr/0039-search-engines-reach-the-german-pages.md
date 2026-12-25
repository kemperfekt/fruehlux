---
title: "ADR-0039: Requests without a language go to the German pages"
date: 2026-12-25
status: Accepted
---

# ADR-0039 – Requests without a language go to the German pages

**Status:** Accepted on 2026-12-25  
**Date:** 2026-12-25  
**Author:** kemperfekt  
**Amends:** [ADR-0026](0026-bilingual-site-with-release-translation.md) (language of a request without `Accept-Language`, `x-default`)

---

## 1. Context

ADR-0026 sends an address without a language prefix to `/de/` if the browser prefers German, otherwise to `/en/`, always as a temporary redirect (302). When it was written, search engines were kept out. Since 2026-12-12 they are invited.

Google's crawler [sends no `Accept-Language`](https://developers.google.com/search/docs/specialty/international/locale-adaptive-pages). It therefore always got the English page, although German is the source language and about 95 % of the audience is in Germany. The project domains and all older addresses lead there too. Google also does [not read a temporary redirect](https://developers.google.com/search/docs/crawling-indexing/301-redirects) as a hint that the target is the main address: it chose `/` instead of `/en/`, and `x-default` on both home pages named `/` as well.

---

## 2. Options Considered

### Option A – German and permanent for requests without a language *(chosen)*
- Pro: one clear main address; search engines reach the German pages; browsers notice nothing.
- Con: one more rule in nginx.

### Option B – Only correct `x-default`
- Pro: smallest change.
- Con: the temporary redirect stays, so Google may keep choosing `/`.

### Option C – `/` always leads to German
- Pro: simplest rule; Google generally [advises against](https://developers.google.com/search/docs/specialty/international/managing-multi-regional-sites) redirects by assumed language.
- Con: English-speaking visitors have to switch by hand.

---

## 3. Decision

**Chosen option:** A. The owner chose it on 2026-12-25.

- A request without `Accept-Language` for an address without a language prefix gets a permanent redirect (301) to the same address under `/de/`.
- Requests that name a language keep the behaviour of ADR-0026: 302 to `/de/` if German comes first, otherwise to `/en/`.
- `x-default` names the English version of each page. English is what visitors with any other language get.

The rule looks at the header, never at the name of a crawler. The answer carries `Vary: Accept-Language`. `/de/` and `/en/` themselves never redirect by language.

---

## 4. Consequences

**Positive:**
- `/` no longer competes with `/en/`.
- Links to the project domains and to older addresses count for the German pages.

**Negative / Trade-offs:**
- Scripts and tools without `Accept-Language` now get German instead of English.
- Google still advises against automatic language redirects in general. They remain only for addresses without a language, and every page links to its other language.

**Risks:**
- Google can take weeks to adopt the change and decides on its own which address it shows. Checked in Search Console through the *Google-selected canonical* of `/de/` and `/en/`.
- A permanent redirect is stored by clients. This concerns only clients that name no language.

---

## 5. References

- [ADR-0024](0024-project-pages-under-attentionmatters-dev.md) – Project pages under attentionmatters.dev
- [ADR-0026](0026-bilingual-site-with-release-translation.md) – attentionmatters.dev in German and English

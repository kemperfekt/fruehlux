---
title: "ADR-0024: Project pages live under attentionmatters.dev, project domains redirect"
date: 2026-12-11
status: Accepted
---

# ADR-0024 – Project pages live under attentionmatters.dev, project domains redirect

**Status:** Accepted (merged by the owner on 2026-12-11)
**Date:** 2026-12-11
**Author:** kemperfekt

Supersedes the per-domain project pages of ADR-0020 and the part of ADR-0023 that makes `wuffchat.de` a project page. The rest of both stays: one sites image, and the WuffChat chat on `app.wuffchat.de`.

---

## 1. Context

Since ADR-0020 and ADR-0023, each project has its own site on its own domain: `fruehlux.de`, `klarflux.de`, `halokline.de` and `wuffchat.de`. Each is a single project page in the shared design; the journal, the legal texts and the umbrella brand stay on `attentionmatters.dev`, and the project pages link back to it.

The owner finds that this splits one site in five. A visitor on `attentionmatters.dev` who opens a project lands on another domain, with another header and menu, and has to come back for the journal or the legal texts. The project domains are better kept for the projects themselves, as the address in a repository or, later, of a product.

WuffChat is a special case: its chat is used like an app on the phone, so it needs a page with nothing around the chat window. That page is the DogBot application on `app.wuffchat.de` (ADR-0023), not a widget on the project page.

---

## 2. Options Considered

### Option A – Paths under attentionmatters.dev, project domains redirect
Each project page becomes a page of the `attentionmatters.dev` site: `/fruehlux/`, `/klarflux/`, `/halokline/`, `/wuffchat/`. The project domains redirect permanently (301) to their page, as long as the project has no product of its own there.
Pros: one site, one design, one menu, one journal; the project domains keep working and add no duplicate content; the sites image serves one host only.
Cons: the pages lose their own address in the browser; a redirect per domain to maintain here.

### Option B – Subdomains of attentionmatters.dev
`fruehlux.attentionmatters.dev` and so on.
Pros: each page keeps an address of its own.
Cons: one more host name, certificate and DNS record per project, and still a separate site in the browser; nothing gained over paths.

### Option C – Keep the project domains as sites
Status quo.
Pros: no change.
Cons: the split described in the context stays.

---

## 3. Decision

**Chosen option:** Option A – paths under `attentionmatters.dev`, project domains redirect.

The owner agreed on 2026-12-11. Paths are the simplest way to keep one site; the redirect keeps the project domains usable without a second copy of the content.

- The project pages are content of the `attentionmatters.dev` site in kemperfekt/sites; the sites image serves `attentionmatters.dev` only.
- `fruehlux.de`, `klarflux.de`, `halokline.de` and `wuffchat.de`, each with `www.`, redirect permanently to `https://attentionmatters.dev/<project>/`, whatever the path. Traefik answers the redirects in `apps/redirects/`, as for `attentionmatters.de` (ADR-0018).
- WuffChat: the project page `/wuffchat/` explains the project and, once the chat runs on `app.wuffchat.de`, links to it with a button. The chat stays a page of its own there, not a widget.
- A project that later gets a product of its own replaces its redirect with that product.

---

## 4. Consequences

**Positive:**
- A visitor stays on one site with one menu; the journal and the project pages link to each other without leaving it.
- The sites image and its nginx configuration shrink to one host.

**Negative / Trade-offs:**
- The project domains no longer show content of their own; links to them take one redirect.
- The certificates for the project domains move from the `sites` namespace to `redirects`; cert-manager issues them anew. The old secrets in `sites` stay until they are deleted by hand.

**Risks:**
- Order matters: the sites image with the new paths must run before the redirects merge, or the redirects lead to a 404. The redirects merge after the image update for kemperfekt/sites is deployed.
- While cert-manager issues the new certificates (usually under a minute), the project domains answer with Traefik's default certificate.

---

## 5. References

- ADR-0018 – Ingress and TLS
- ADR-0020 – Landing pages from one repository
- ADR-0022 – Journal on attentionmatters.dev
- ADR-0023 – wuffchat.de becomes a project page, the chat moves to app.wuffchat.de

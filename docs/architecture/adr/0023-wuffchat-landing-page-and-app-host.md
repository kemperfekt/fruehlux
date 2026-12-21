---
title: "ADR-0023: wuffchat.de becomes a project page, the chat moves to app.wuffchat.de"
date: 2026-12-10
status: Accepted
---

# ADR-0023 – wuffchat.de becomes a project page, the chat moves to app.wuffchat.de

**Status:** Accepted (merged by the owner on 2026-12-10)
**Date:** 2026-12-10
**Author:** kemperfekt

Supersedes the "Not in scope" note on `wuffchat.de` in ADR-0020. The rest of ADR-0020 stays.

---

## 1. Context

ADR-0020 left `wuffchat.de` to the DogBot project. Since 2026-12-10 the host routes straight to the DogBot application, behind the GitHub login (ADR-0019), so a visitor sees only GitHub's sign-in page.

The owner wants `wuffchat.de` to work like the other project pages (fruehlux.de, klarflux.de, halokline.de): a public page in the shared design that explains what WuffChat is, shows its journal posts and leads to the chat with a button. The chat itself stays behind a login. WuffChat is a service for dog owners, not only a portfolio piece, so the page is its front door.

The chat UI is a lean static page served by the DogBot API at `GET /`, next to `POST /chat` (dogbot ADR-010).

---

## 2. Options Considered

### Option A – Project page on wuffchat.de, chat on app.wuffchat.de
`wuffchat.de` is served by the sites image like the other project pages; the DogBot application, with its login, moves to its own host `app.wuffchat.de`. The page links there with a button.
Pros: same pattern and pipeline as the other pages; the application keeps its own origin, so its UI, API and login cookie stay as they are; each part can change without the other.
Cons: one more host name, DNS record and certificate; the GitHub OAuth app's callback URL has to move to the new host.

### Option B – Landing page inside the DogBot application
DogBot serves the landing page and the chat on `wuffchat.de`, the chat after login.
Pros: one host, the chat could sit on the same page.
Cons: the landing page leaves the shared theme and pipeline; it needs a richer UI than dogbot ADR-010 allows; the landing page would have to stay outside the login, which splits one application into public and protected routes.

### Option C – Path routing on one host
`wuffchat.de/` goes to sites, `wuffchat.de/chat` and the API paths go to DogBot.
Pros: one host name.
Cons: the DogBot UI lives at `/` and calls `/chat`; moving it under a prefix changes the application, and every new path needs a routing rule here. Fragile for little gain.

---

## 3. Decision

**Chosen option:** Option A – project page on `wuffchat.de`, chat on `app.wuffchat.de`.

The owner chose it on 2026-12-10 as the smallest step that follows the pattern of the other project pages. Integrating the chat into the page stays possible later.

---

## 4. Consequences

**Positive:**
- `wuffchat.de` explains WuffChat to everyone, in the shared design, with its journal posts.
- The DogBot application does not change; only its host name moves.

**Negative / Trade-offs:**
- The owner sets `A` and `AAAA` records for `app.wuffchat.de` and changes the callback URL of the GitHub OAuth app to `https://app.wuffchat.de/oauth2/callback`.
- `apps/dogbot/ingress.yaml`, `platform/auth/callbacks.yaml` and `whitelist-domain` in `platform/auth/oauth2-proxy.yaml` move to `app.wuffchat.de`; `wuffchat.de` and `www.wuffchat.de` join `apps/sites/ingress.yaml` with a certificate from Let's Encrypt production.
- The login still admits only the owner (ADR-0019). Signing in other dog owners is a separate decision (accounts, privacy, cost limits).

- Interim (owner, 2026-12-11): the project page goes live first, without the button. Until the DNS records and the callback for `app.wuffchat.de` exist, the DogBot application has no public host; it keeps running inside the cluster. The button is added when the chat moves.

**Risks:**
- Order matters: the DNS record and the OAuth callback must be in place before the DogBot ingress moves, or the owner cannot reach the chat until they are. The runbook lists the steps.

---

## 5. References

- ADR-0018 – Ingress and TLS
- ADR-0019 – GitHub login in front of unreleased applications
- ADR-0020 – Landing pages from one repository
- ADR-0022 – Journal on attentionmatters.dev
- kemperfekt/dogbot ADR-010 – Lean chat UI served by the API

---
title: "ADR-0027: Release WuffChat without the login, protected by its own limits"
date: 2026-12-11
status: Accepted
---

# ADR-0027 – Release WuffChat without the login, protected by its own limits

**Status:** Accepted
**Date:** 2026-12-11
**Author:** kemperfekt

---

## 1. Context

ADR-0019 puts unreleased applications behind a GitHub login that admits only the owner, and ADR-0023 keeps the WuffChat chat (DogBot) behind it on `app.wuffchat.de`. The platform contract already names the release step: the owner merges the pull request that removes the login from the route.

The owner wants visitors to try WuffChat without signing in (2026-12-11): one or two short conversations, then a note that asks them to get in touch by e-mail. Every message costs OpenAI money (about 0.045 USD with a cold prompt cache, about 0.007 USD with a warm one; a conversation of five messages about 0.07 USD), so bots and scripts must not be able to spend the budget. The pages load nothing from third parties, so a hosted captcha is out.

---

## 2. Options Considered

### Option A – Keep the login, add accounts for other dog owners
Strong protection, but every visitor needs a GitHub account and the owner's approval. Not a trial.

### Option B – Public, protected by DogBot's own limits
DogBot already enforces its business limits (platform contract). It adds (kemperfekt/dogbot #79): two trial conversations per visitor, counted by a cookie and by the client IP (at most two new conversations per IP in 24 hours, IPs kept only as salted hashes in memory), at most 10 messages per conversation, a daily budget of 0.50 USD from the usage OpenAI reports, `POST /chat` only from the chat page (`Origin` and `Sec-Fetch-Site`), and `robots.txt` with `X-Robots-Tag: noindex`. The OpenAI project limit stays the last line.

### Option C – Option B plus a proof-of-work challenge in the browser
About one second of hashing before each new conversation slows down mass requests. A remote-controlled browser still passes, so it adds code without changing the worst case.

---

## 3. Decision

**Chosen option:** Option B – public, protected by DogBot's own limits (owner's choice of 2026-12-11, including the daily budget of 0.50 USD and the plain origin check over a proof-of-work).

The worst case is bounded by money, not by the gate: a bot that drives a real browser can use up the daily budget, which costs at most 0.50 USD a day and closes the chat for that day. That is acceptable for a free preview; a login would protect better but would end the trial idea.

Details:

- The DogBot route on `app.wuffchat.de` gets no `auth-github-login` middleware. The OAuth callback for that host is not needed; the login stays a platform service for other unreleased applications (ADR-0019 stays in force for them).
- Traefik must pass the `Host` header unchanged and the real client address (`externalTrafficPolicy: Local`, ADR-0018); otherwise the origin check fails or all visitors share one IP limit.
- The release itself is the pull request that adds the route without the middleware, merged by the owner as the platform contract says.

---

## 4. Consequences

**Positive:**
- Visitors can try WuffChat at once, on any device, without an account.
- No new platform component; the protection lives where the costs are known (platform contract).

**Negative / Trade-offs:**
- Larger attack surface: the chat API is reachable by everyone. Abuse costs at most the daily budget and makes the chat unavailable for the rest of that day.
- Counters live in memory of the single instance; a restart forgets them, so a visitor may get another trial after a deploy.
- The owner is limited too once the route is public; an exemption is a later change in DogBot.
- The privacy policy names the cookie and the hashed IP (kemperfekt/Attention-Matters `docs/legal/`); the cookie is treated as strictly necessary (§ 25 Abs. 2 Nr. 2 TDDDG), so there is no consent banner.

**Risks:**
- A bot exhausts the budget every day. Noticed by the owner through the OpenAI usage page and budget e-mails; the answer is to put the login back (one line in the route) or to lower the budget.
- Visitors behind one shared address (office, mobile carrier) share two trials a day.

---

## 5. References

- ADR-0018 – Ingress and TLS
- ADR-0019 – GitHub login in front of unreleased applications
- ADR-0023 – wuffchat.de becomes a project page, the chat moves to app.wuffchat.de
- `docs/platform-contract.md` – access before release, abuse protection
- kemperfekt/dogbot #79 and `docs/deployment/questions.md` Q9

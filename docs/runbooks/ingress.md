# Runbook: ingress and TLS

Public entry to the cluster (ADR-0018): fixed addresses, Traefik, cert-manager with Let's Encrypt.

## Fixed addresses

The addresses are the Terraform outputs `server_ipv4` and `server_ipv6` (workflow *Terraform*, job log of the apply). They do not change when the cluster is destroyed and recreated.

The addresses were adopted from the running server on 2026-12-10 (IPv4 `5.222.50.66`, IPv6 network `2a01:4f9:c015:fc02::/64`); the server links them in its `public_net`, so that a new server takes them.

## DNS records

The domains are hosted outside Hetzner; the owner sets the records once in the provider's console. For each host name:

| Type | Value |
| --- | --- |
| `A` | `server_ipv4` |
| `AAAA` | first address of `server_ipv6` (the network ends in `::/64`; use `::1`) |

Host names in use:

| Host name | Application | Since |
| --- | --- | --- |
| `attentionmatters.de`, `www.attentionmatters.de` | redirect to `attentionmatters.dev` (`apps/redirects/`) | 2026-12-10 |
| `attentionmatters.dev`, `www.attentionmatters.dev` | personal homepage, journal and project pages under `/fruehlux/`, `/klarflux/`, `/halokline/`, `/wuffchat/` (kemperfekt/sites), `apps/sites/ingress.yaml` | 2026-12-10 |
| `fruehlux.de`, `www.fruehlux.de` | redirect to `attentionmatters.dev/fruehlux/` (`apps/redirects/`, ADR-0024) | records set 2026-12-10 |
| `halokline.de`, `www.halokline.de` | redirect to `attentionmatters.dev/halokline/` (`apps/redirects/`, ADR-0024) | records set 2026-12-10 |
| `klarflux.de`, `www.klarflux.de` | redirect to `attentionmatters.dev/klarflux/` (`apps/redirects/`, ADR-0024) | records set 2026-12-10 |
| `wuffchat.de`, `www.wuffchat.de` | redirect to `attentionmatters.dev/wuffchat/` (`apps/redirects/`, ADR-0024) | 2026-12-10 |
| `app.wuffchat.de` | WuffChat chat (DogBot), public without the GitHub login, protected by DogBot's own limits (ADR-0027, proposed; replaces the login of ADR-0023 for this host) | planned: records not set yet; then add `apps/dogbot/ingress.yaml` back with this host and without the login middleware |

None of these domains sends or receives mail: each has `TXT v=spf1 -all` and `_dmarc TXT v=DMARC1; p=reject;`, so nobody can send mail in its name.

Check from anywhere: `dig +short A <host>` and `dig +short AAAA <host>`.

## Adding a site

1. The site's folder under `apps/` gets an `Ingress` with `ingressClassName: traefik`, its host name, a TLS section and the annotation `cert-manager.io/cluster-issuer: letsencrypt-staging`.
2. The owner sets the DNS records; the pull request merges once DNS answers.
3. When the staging certificate is ready, switch the annotation to `letsencrypt-production` and delete the old secret so cert-manager issues a new one.

## GitHub login (ADR-0019)

- Protect a route: add `auth-github-login@kubernetescrd` to its `traefik.ingress.kubernetes.io/router.middlewares` annotation and add its host to `platform/auth/callbacks.yaml` and to `whitelist-domain` in `platform/auth/oauth2-proxy.yaml`. A GitHub OAuth app accepts one callback host (`https://app.wuffchat.de/oauth2/callback`, ADR-0023); a second host needs a GitHub App instead (ADR-0019).
- Credentials: the owner stores `OAUTH_CLIENT_ID` and `OAUTH_CLIENT_SECRET` as secrets of the environment `production`, then runs *Encrypt secrets*. Each run generates a new cookie secret, which only signs the owner out.
- Check after a change: a private browser window must land on GitHub's sign-in; a signed-in account other than `kemperfekt` must get 403.
- Release an application: remove the middleware from its route by pull request.

## Checks (over the tailnet)

```bash
tailscale ssh root@fruehlux-k3s
kubectl get kustomizations -n flux-system          # platform-controllers, platform-config, apps Ready
kubectl get helmreleases -A                        # cert-manager, oauth2-proxy Ready
kubectl get clusterissuers                         # both Ready
kubectl get certificates -A                        # READY True
kubectl -n kube-system logs deploy/traefik --tail=50   # access log
```

## Typical faults

- **Certificate not ready:** `kubectl describe certificate -n <ns> <name>`, then the `challenges` of that namespace. Usual causes: DNS does not point to the fixed address yet, or port 80 is blocked.
- **404 for a host:** no `Ingress` with that host name, or the application's `Kustomization` failed.
- **502 or 504:** the application's pod is not ready or its network policy does not allow traffic from Traefik.

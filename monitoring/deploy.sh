#!/bin/bash
# Deploys the monitoring stack on the Synology (ADR-0034). Run it as an
# administrator over SSH:  sudo bash deploy.sh
#
# It downloads monitoring/ from the latest commit on main of kemperfekt/fruehlux
# into $MONITORING_DIR/current, writes the git-ignored .env once (Tailscale
# address, Grafana password, Pushover keys, heartbeat URL), starts the stack with Docker Compose and checks
# that it answers. Ports listen on the Tailscale address if it is on an
# interface, otherwise on 127.0.0.1 (see bind_address). The deployed commit
# is recorded in $MONITORING_DIR/DEPLOYED.
# The privacy statement names the NAS as storage of access logs (2026-12-20),
# so Loki starts with the rest; --with-loki is still accepted and changes nothing.
set -euo pipefail

REPO="kemperfekt/fruehlux"
DIR="${MONITORING_DIR:-/volume1/docker/fruehlux-monitoring}"
SERVICES=(prometheus pushgateway blackbox loki grafana)
PATH="/usr/local/bin:/usr/bin:/bin:${PATH}"

log() { printf '== %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

for arg in "$@"; do
  case "$arg" in
    --with-loki) ;;
    *) fail "unknown argument: $arg" ;;
  esac
done

compose() {
  if docker compose version >/dev/null 2>&1; then
    docker compose "$@"
  elif command -v docker-compose >/dev/null 2>&1; then
    docker-compose "$@"
  else
    fail "neither 'docker compose' nor 'docker-compose' found"
  fi
}

fetch() { # commit -> extracts monitoring/ of that commit into $DIR/current
  local commit="$1" tmp
  tmp="$(mktemp -d "$DIR/.download.XXXXXX")"
  if [ -n "${MONITORING_SOURCE:-}" ]; then
    cp -R "$MONITORING_SOURCE" "$tmp/monitoring"
  else
    curl -fsSL "https://codeload.github.com/$REPO/tar.gz/$commit" |
      tar -xz -C "$tmp" --strip-components=1 "fruehlux-$commit/monitoring"
  fi
  rm -rf "$DIR/previous"
  if [ -d "$DIR/current" ]; then mv "$DIR/current" "$DIR/previous"; fi
  mv "$tmp/monitoring" "$DIR/current"
  rm -rf "$tmp"
}

latest_commit() {
  if [ -n "${MONITORING_SOURCE:-}" ]; then
    echo "local"
    return
  fi
  curl -fsSL -H "Accept: application/vnd.github.sha" "https://api.github.com/repos/$REPO/commits/main"
}

tailscale_address() {
  local ts
  for ts in tailscale /var/packages/Tailscale/target/bin/tailscale; do
    if command -v "$ts" >/dev/null 2>&1; then
      "$ts" ip -4 2>/dev/null | head -n 1
      return
    fi
  done
}

is_local() { # address -> true if a network interface of this host has it
  local interfaces
  interfaces="$(ip -4 -o addr show 2>/dev/null || ifconfig 2>/dev/null || true)"
  grep -Eq "inet (addr:)?$1[/ ]" <<<"$interfaces"
}

# The Tailscale address if this host has it on an interface; otherwise
# 127.0.0.1. Tailscale on Synology runs in userspace networking mode by
# default: the 100.x address is on no interface, and tailscaled forwards
# tailnet connections to 127.0.0.1, which also keeps the ports closed to the LAN.
bind_address() {
  local ts
  ts="$(tailscale_address)"
  if [ -n "$ts" ] && is_local "$ts"; then
    echo "$ts"
  else
    echo "127.0.0.1"
  fi
}

valid_address() {
  [[ "$1" == "127.0.0.1" || "$1" =~ ^100\.[0-9]+\.[0-9]+\.[0-9]+$ ]]
}

write_env() {
  local address password
  address="${BIND_ADDRESS:-$(bind_address)}"
  valid_address "$address" || fail "neither 127.0.0.1 nor a Tailscale address: $address"
  password="${GRAFANA_ADMIN_PASSWORD:-}"
  if [ -z "$password" ]; then
    read -r -s -p "New Grafana admin password (at least 16 characters): " password
    echo
  fi
  [ "${#password}" -ge 16 ] || fail "password shorter than 16 characters"
  umask 077
  printf 'BIND_ADDRESS=%s\nGRAFANA_ADMIN_USER=admin\nGRAFANA_ADMIN_PASSWORD=%s\n' "$address" "$password" >"$DIR/.env"
  log "wrote $DIR/.env (address $address)"
}

fix_bind_address() { # an address that is on no interface cannot be bound
  local current new
  # shellcheck disable=SC1091
  current="$(. "$DIR/.env" && echo "$BIND_ADDRESS")"
  if ! is_local "$current"; then
    new="$(bind_address)"
    sed -i "s/^BIND_ADDRESS=.*/BIND_ADDRESS=$new/" "$DIR/.env"
    log "BIND_ADDRESS $current is on no interface; using $new"
  fi
}

ensure_secret() { # name regex hint -> asks once, keeps the value in .env
  local name="$1" pattern="$2" hint="$3" value
  grep -q "^$name=." "$DIR/.env" && return
  value="${!name:-}"
  if [ -z "$value" ]; then
    read -r -s -p "$name (from 1Password, entry Pushover): " value
    echo
  fi
  # Pasting can add bracketed-paste markers, spaces or a line break.
  value="${value//$'\e[200~'/}"
  value="${value//$'\e[201~'/}"
  value="$(printf '%s' "$value" | tr -d '[:space:][:cntrl:]')"
  [[ "$value" =~ $pattern ]] || fail "$name must be $hint, got ${#value} characters"
  sed -i "/^$name=/d" "$DIR/.env"
  printf '%s=%s\n' "$name" "$value" >>"$DIR/.env"
  log "added $name to $DIR/.env"
}

ensure_alert_secrets() { # alerts go to Pushover, the heartbeat to healthchecks.io
  ensure_secret PUSHOVER_USER_KEY '^[A-Za-z0-9]{30}$' "30 letters or digits"
  ensure_secret PUSHOVER_APP_TOKEN '^[A-Za-z0-9]{30}$' "30 letters or digits"
  ensure_secret HEALTHCHECKS_PING_URL '^https://hc-ping\.com/[0-9a-f-]{36}$' \
    "a ping URL https://hc-ping.com/<uuid>"
}

check() { # url [seconds] -> waits for HTTP 200, by default up to 60 s
  local url="$1" tries=$(( ${2:-60} / 2 ))
  for _ in $(seq 1 "$tries"); do
    if curl -fs -o /dev/null "$url"; then
      log "ok: $url"
      return
    fi
    sleep 2
  done
  fail "no answer from $url"
}

mkdir -p "$DIR"
commit="$(latest_commit)"
log "deploying $REPO monitoring/ at $commit"
fetch "$commit"
if [ -f "$DIR/.env" ]; then fix_bind_address; else write_env; fi
ensure_alert_secrets

log "starting: ${SERVICES[*]}"
# Recreate every time: the bind mounts point into current/, which each deploy
# replaces, and compose does not notice changed config files on its own.
compose --project-directory "$DIR/current" --env-file "$DIR/.env" \
  -f "$DIR/current/compose.yaml" up -d --force-recreate "${SERVICES[@]}"

# shellcheck disable=SC1091
address="$(. "$DIR/.env" && echo "$BIND_ADDRESS")"
check "http://$address:9090/-/ready"
check "http://$address:9091/-/ready"
# Grafana migrates its database on the first start; on NAS disks that takes
# several minutes.
check "http://$address:3000/api/health" 600
check "http://$address:3100/ready"

printf '%s %s\n' "$commit" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$DIR/DEPLOYED"
log "done; Grafana: http://$(tailscale_address || true):3000 in the tailnet"

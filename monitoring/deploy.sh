#!/bin/bash
# Deploys the monitoring stack on the Synology (ADR-0034). Run it as an
# administrator over SSH:  sudo bash deploy.sh [--with-loki]
#
# It downloads monitoring/ from the latest commit on main of kemperfekt/fruehlux
# into $MONITORING_DIR/current, writes the git-ignored .env once (Tailscale
# address, Grafana password), starts the stack with Docker Compose and checks
# that it answers. The deployed commit is recorded in $MONITORING_DIR/DEPLOYED.
# Loki starts only with --with-loki (privacy statement first).
set -euo pipefail

REPO="kemperfekt/fruehlux"
DIR="${MONITORING_DIR:-/volume1/docker/fruehlux-monitoring}"
SERVICES=(prometheus pushgateway blackbox grafana)
PATH="/usr/local/bin:/usr/bin:/bin:${PATH}"

log() { printf '== %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

for arg in "$@"; do
  case "$arg" in
    --with-loki) SERVICES+=(loki) ;;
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

write_env() {
  local address password
  address="${BIND_ADDRESS:-$(tailscale_address)}"
  [ -n "$address" ] || read -r -p "Tailscale address of this NAS (100.x.y.z): " address
  [[ "$address" =~ ^100\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "not a Tailscale address: $address"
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

check() { # url -> waits up to 60 s for HTTP 200
  local url="$1"
  for _ in $(seq 1 30); do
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
[ -f "$DIR/.env" ] || write_env

log "starting: ${SERVICES[*]}"
compose --project-directory "$DIR/current" --env-file "$DIR/.env" \
  -f "$DIR/current/compose.yaml" up -d "${SERVICES[@]}"

# shellcheck disable=SC1091
address="$(. "$DIR/.env" && echo "$BIND_ADDRESS")"
check "http://$address:9090/-/ready"
check "http://$address:9091/-/ready"
check "http://$address:3000/api/health"
if [[ " ${SERVICES[*]} " == *" loki "* ]]; then
  check "http://$address:3100/ready"
fi

printf '%s %s\n' "$commit" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$DIR/DEPLOYED"
log "done; Grafana: http://$address:3000"

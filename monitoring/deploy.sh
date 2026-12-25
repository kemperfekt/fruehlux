#!/bin/bash
# Deploys the monitoring stack on the Synology (ADR-0034). Run it as an
# administrator over SSH:  sudo bash deploy.sh
#
# It downloads monitoring/ from the latest commit on main of kemperfekt/fruehlux
# into $MONITORING_DIR/current, writes the git-ignored .env once (Tailscale
# address, Grafana password, Pushover keys, heartbeat URL, Umami secrets), starts the stack with Docker Compose and checks
# that it answers. Ports listen on the Tailscale address if it is on an
# interface, otherwise on 127.0.0.1 (see bind_address). The deployed commit
# is recorded in $MONITORING_DIR/DEPLOYED.
# The privacy statement names the NAS as storage of access logs (2026-12-20),
# so Loki starts with the rest; --with-loki is still accepted and changes nothing.
#
# --unattended (ADR-0036): for the daily scheduled task in DSM. Deploys only if
# the latest change to monitoring/ on main differs from DEPLOYED, never asks
# (a missing secret stops it before any change), and if a service does not
# answer it restores previous/. Every unattended run records its result in the
# Pushgateway (job monitoring_deploy) for the alerts "Monitoring deploy failed"
# and "Monitoring deploy task not running".
#
# Before every update it dumps Umami's database, because a rollback restores
# only the configuration (README, "Restore Umami after a failed update"). Without
# a dump there is no update; --skip-umami-backup, for a run by hand, overrides that.
set -euo pipefail

REPO="kemperfekt/fruehlux"
DIR="${MONITORING_DIR:-/volume1/docker/fruehlux-monitoring}"
SERVICES=(prometheus pushgateway blackbox loki grafana umami-db umami umami-maintenance umami-filter)
PATH="/usr/local/bin:/usr/bin:/bin:${PATH}"

log() { printf '== %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

UNATTENDED=0
UMAMI_BACKUP=1
for arg in "$@"; do
  case "$arg" in
    --with-loki) ;;
    --unattended) UNATTENDED=1 ;;
    --skip-umami-backup) UMAMI_BACKUP=0 ;;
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
    curl -fsSL --max-time 300 "https://codeload.github.com/$REPO/tar.gz/$commit" |
      tar -xz -C "$tmp" --strip-components=1 "fruehlux-$commit/monitoring"
  fi
  rm -rf "$DIR/previous"
  if [ -d "$DIR/current" ]; then mv "$DIR/current" "$DIR/previous"; fi
  mv "$tmp/monitoring" "$DIR/current"
  rm -rf "$tmp"
}

latest_commit() { # the latest commit on main that changed monitoring/
  if [ -n "${MONITORING_SOURCE:-}" ]; then
    echo "${MONITORING_COMMIT:-local}"
    return
  fi
  curl -fsSL --max-time 60 "https://api.github.com/repos/$REPO/commits?sha=main&path=monitoring&per_page=1" |
    grep -m 1 -o '"sha": *"[0-9a-f]\{40\}"' | grep -o '[0-9a-f]\{40\}'
}

deployed_commit() {
  if [ -f "$DIR/DEPLOYED" ]; then cut -d ' ' -f 1 "$DIR/DEPLOYED"; fi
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

env_value() { # name -> its value in .env, read as text and never run as code
  sed -n "s/^$1=//p" "$DIR/.env" | tail -n 1
}

write_env() {
  local address password
  address="${BIND_ADDRESS:-$(bind_address)}"
  valid_address "$address" || fail "neither 127.0.0.1 nor a Tailscale address: $address"
  password="${GRAFANA_ADMIN_PASSWORD:-}"
  if [ -z "$password" ] && [ "$UNATTENDED" = 1 ]; then
    fail "$DIR/.env missing; run deploy.sh once by hand"
  fi
  if [ -z "$password" ]; then
    read -r -s -p "New Grafana admin password (at least 16 characters): " password
    echo
  fi
  [ "${#password}" -ge 16 ] || fail "password shorter than 16 characters"
  # Compose would change these characters when it reads .env.
  [[ "$password" =~ [[:space:]\$\#\'\"\`\\] ]] &&
    fail "password must not contain spaces, quotes, backslashes, \$, # or \`"
  umask 077
  printf 'BIND_ADDRESS=%s\nGRAFANA_ADMIN_USER=admin\nGRAFANA_ADMIN_PASSWORD=%s\n' "$address" "$password" >"$DIR/.env"
  log "wrote $DIR/.env (address $address)"
}

fix_bind_address() { # an address that is on no interface cannot be bound
  local current new
  current="$(env_value BIND_ADDRESS)"
  if ! is_local "$current"; then
    new="$(bind_address)"
    sed -i "s/^BIND_ADDRESS=.*/BIND_ADDRESS=$new/" "$DIR/.env"
    log "BIND_ADDRESS $current is on no interface; using $new"
  fi
}

ensure_secret() { # name regex hint entry -> asks once, keeps the value in .env
  local name="$1" pattern="$2" hint="$3" entry="${4:-Pushover}" value
  grep -q "^$name=." "$DIR/.env" && return
  value="${!name:-}"
  if [ -z "$value" ] && [ "$UNATTENDED" = 1 ]; then
    fail "$name missing in $DIR/.env; run deploy.sh once by hand"
  fi
  if [ -z "$value" ]; then
    read -r -s -p "$name (from 1Password, entry $entry): " value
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

umami_installed() { # true if Umami's database volume exists on this host
  local volumes
  command -v docker >/dev/null 2>&1 || return 1
  volumes="$(docker volume ls --quiet)" || fail "cannot list the Docker volumes"
  grep -qx fruehlux-monitoring_umami-data <<<"$volumes"
}

ensure_umami_secrets() { # Umami (ADR-0038); all but the admin password are generated
  local name
  ensure_secret UMAMI_ADMIN_PASSWORD '^[A-Za-z0-9_.-]{16,72}$' \
    "16 to 72 letters, digits, dots, hyphens or underscores" Umami
  for name in UMAMI_DB_PASSWORD UMAMI_APP_SECRET UMAMI_TWO_FACTOR_KEY; do
    grep -q "^$name=." "$DIR/.env" && continue
    # An existing database only opens with the values it was created with.
    if umami_installed; then
      fail "$name missing in $DIR/.env, but Umami has data; restore the value from a backup of .env"
    fi
    sed -i "/^$name=/d" "$DIR/.env"
    printf '%s=%s\n' "$name" "$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')" >>"$DIR/.env"
    log "generated $name in $DIR/.env"
  done
}

check() { # url [seconds] -> waits for HTTP 200, by default up to 60 s
  local url="$1" end=$((SECONDS + ${2:-60}))
  while [ "$SECONDS" -lt "$end" ]; do
    if curl -fs --max-time 5 -o /dev/null "$url"; then
      log "ok: $url"
      return 0
    fi
    sleep 2
  done
  printf 'no answer from %s\n' "$url" >&2
  return 1
}

check_blackbox() { # publishes no port, so ask inside its container, up to 60 s
  local end=$((SECONDS + 60))
  while [ "$SECONDS" -lt "$end" ]; do
    if stack exec -T blackbox wget -q -T 5 -O /dev/null http://127.0.0.1:9115/-/healthy </dev/null; then
      log "ok: blackbox exporter"
      return 0
    fi
    sleep 2
  done
  printf 'no answer from the blackbox exporter\n' >&2
  return 1
}

stack() { # compose on the version in current/
  compose --project-directory "$DIR/current" --env-file "$DIR/.env" \
    -f "$DIR/current/compose.yaml" "$@"
}

backup_umami() { # dumps the database while the deployed version still runs
  umami_installed || return 0
  if [ "$UMAMI_BACKUP" = 0 ]; then
    log "updating without a backup of Umami"
    return 0
  fi
  # The name matches the daily dumps, so umami/maintain.sh deletes it after 14 days.
  # shellcheck disable=SC2016 # expanded in the container
  stack exec -T umami-maintenance timeout 600 sh -euc '
    umask 077
    file="/var/lib/postgresql/data/umami-$(date -u +%Y-%m-%d-%H%M%S)-update.dump"
    pg_dump --format=custom --file="$file.part"
    pg_restore --list "$file.part" >/dev/null
    mv "$file.part" "$file"
    echo "== Umami saved to $file"' </dev/null
}

start() { # starts the stack from current/
  local services=("${SERVICES[@]}")
  # A restored version from before ADR-0038 has no Umami.
  [ -d "$DIR/current/umami" ] || services=("${services[@]:0:5}")
  log "starting: ${services[*]}"
  # Recreate every time: the bind mounts point into current/, which each deploy
  # replaces, and compose does not notice changed config files on its own.
  stack up -d --force-recreate "${services[@]}"
}

healthy() { # every service answers
  local address
  address="$(env_value BIND_ADDRESS)"
  check "http://$address:9090/-/ready" &&
    check "http://$address:9091/-/ready" &&
    # Grafana migrates its database on the first start; on NAS disks that
    # takes several minutes.
    check "http://$address:3000/api/health" 600 &&
    check "http://$address:3100/ready" &&
    check_blackbox || return 1
  [ -d "$DIR/current/umami" ] || return 0
  check "http://$address:3001/healthz" && check "http://$address:3002/api/heartbeat"
}

record() { # success(0|1) -> result of an unattended deploy, for the alert
  local address
  [ "$UNATTENDED" = 1 ] || return 0
  address="$(env_value BIND_ADDRESS)"
  printf 'fruehlux_monitoring_deploy_success %s\nfruehlux_monitoring_deploy_timestamp_seconds %s\n' \
    "$1" "$(date +%s)" |
    curl -fs --max-time 10 --data-binary @- "http://$address:9091/metrics/job/monitoring_deploy" ||
    log "could not record the result in the Pushgateway"
}

rollback() {
  [ -d "$DIR/previous" ] || fail "deploy failed and there is no previous/ to restore"
  log "deploy failed; restoring previous/"
  rm -rf "$DIR/failed"
  mv "$DIR/current" "$DIR/failed"
  mv "$DIR/previous" "$DIR/current"
  start || log "not every service started"
  healthy || { record 0; fail "previous/ does not answer either"; }
  record 0
  fail "deploy failed and was rolled back; the failed version is in $DIR/failed"
}

mkdir -p "$DIR"
if [ "$UNATTENDED" = 1 ]; then
  if command -v flock >/dev/null 2>&1; then
    exec 9>"$DIR/.lock"
    flock -n 9 || fail "another deploy is running"
  fi
  [ -f "$DIR/.env" ] || fail "$DIR/.env missing; run deploy.sh once by hand"
fi
commit="$(latest_commit)"
[ -n "$commit" ] || fail "could not read the latest commit of monitoring/"
if [ "$UNATTENDED" = 1 ] && [ "$commit" = "$(deployed_commit)" ]; then
  log "up to date at $commit"
  record 1
  exit 0
fi
if [ -f "$DIR/.env" ]; then fix_bind_address; else write_env; fi
ensure_alert_secrets
ensure_umami_secrets
log "deploying $REPO monitoring/ at $commit"
backup_umami || {
  record 0
  fail "Umami could not be saved; nothing was changed (see --skip-umami-backup)"
}
fetch "$commit"

start || rollback
healthy || rollback

printf '%s %s\n' "$commit" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$DIR/DEPLOYED"
record 1
log "done; in the tailnet: Grafana http://$(tailscale_address || true):3000, Umami http://$(tailscale_address || true):3002"

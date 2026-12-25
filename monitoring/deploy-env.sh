# Part of deploy.sh, which sources it: everything about .env on the NAS, that is
# the bind address and the secrets. Needs $DIR, $UNATTENDED, log and fail.
# shellcheck shell=bash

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

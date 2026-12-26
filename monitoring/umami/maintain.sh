#!/bin/sh
# Maintenance of the Umami database (ADR-0038): set-up at the start, then once
# at the start and every day at 10:30 UTC monthly totals, deletion after 90
# days and a dump that is kept for 14 days. A successful run is reported to the
# Pushgateway; the alert "Web analytics clean-up overdue" watches it. After that
# it writes the report of totals (ADR-0040), which the filter hands out.
set -eu
umask 077

BACKUPS=/var/lib/postgresql/data
REPORT=/var/run/postgresql/report.json
sql() { psql -v ON_ERROR_STOP=1 --quiet --no-psqlrc "$@"; }

run() {
  sql -f /maintenance/retention.sql >/dev/null || return 1
  file="$BACKUPS/umami-$(date -u +%Y-%m-%d).dump"
  pg_dump --format=custom --file="$file.part" || return 1
  mv "$file.part" "$file" || return 1
  # A dump from day 0 is gone on day 14.
  find "$BACKUPS" -name 'umami-*' -mmin +$((13 * 1440 + 720)) -delete || return 1
  printf 'fruehlux_umami_maintenance_timestamp_seconds %s\n' "$(date +%s)" >/tmp/metrics
  wget -q -T 10 -O /dev/null --post-file=/tmp/metrics \
    http://pushgateway:9091/metrics/job/umami_maintenance ||
    echo "could not record the result in the Pushgateway"
}

# Separate from run: a failed report must not look like a missed deletion. The
# old file then stays, and its reader sees the old date.
report() {
  sql --tuples-only --no-align -f /maintenance/report.sql >"$REPORT.part" || return 1
  chmod 644 "$REPORT.part" && mv "$REPORT.part" "$REPORT"
}

sql -v admin_password="$UMAMI_ADMIN_PASSWORD" -f /maintenance/setup.sql
touch /tmp/ready

while true; do
  if run; then echo "maintenance done"; else echo "maintenance failed" >&2; fi
  report || echo "report failed" >&2
  now="$(date +%s)"
  next=$((now / 86400 * 86400 + 37800))
  [ "$next" -gt "$now" ] || next=$((next + 86400))
  sleep $((next - now)) &
  wait $!
done

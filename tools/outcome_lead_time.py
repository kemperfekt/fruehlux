"""Time from change to live for fruehlux's outcome figures (ADR-0034, docs/outcome-kpis.md).

A change is live when its deployment pull request merges: the bot opens
``chore: deploy <name> main-<YYYYMMDDHHMMSS>-<sha>`` from branch
``bot/<app>-<tag>`` (tools/update_image_tag.py), and Flux applies it within a
minute. The tag's timestamp is the UTC commit time of the change on the
application's main branch. Lead time = merge time - tag time.

Prints the figures in the Prometheus text format for the Pushgateway:
last lead time, 30-day average and count per application and for all, and the
DORA performance level of the 30-day average.

Usage: ``python3 tools/outcome_lead_time.py <owner/repository>`` with
``GH_TOKEN`` set; the repository's pull requests are public.
"""

from __future__ import annotations

import json
import os
import re
import sys
import urllib.request
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

BRANCH = re.compile(r"^bot/(?P<app>[a-z0-9-]+)-main-(?P<ts>[0-9]{14})-[0-9a-f]{7}$")
WINDOW = timedelta(days=30)

# Lead time for changes, DORA 2024 State of DevOps report (the last edition with
# performance levels; the 2025 report shows distributions instead).
# Level 4 elite: < 1 day, 3 high: < 1 week, 2 medium: < 1 month, 1 low: longer.
LEVELS = ((timedelta(days=1), 4), (timedelta(weeks=1), 3), (timedelta(days=30), 2))


@dataclass(frozen=True)
class Deployment:
    app: str
    merged_at: datetime
    lead_time: timedelta


def deployment(pull: dict) -> Deployment | None:
    """Return the deployment a merged bot pull request stands for, or None."""
    match = BRANCH.match(pull.get("head", {}).get("ref", ""))
    if not match or not pull.get("merged_at"):
        return None
    merged = datetime.fromisoformat(pull["merged_at"].replace("Z", "+00:00"))
    changed = datetime.strptime(match["ts"], "%Y%m%d%H%M%S").replace(tzinfo=UTC)
    return Deployment(match["app"], merged, merged - changed)


def level(average: timedelta) -> int:
    for limit, value in LEVELS:
        if average < limit:
            return value
    return 1


def figures(deployments: list[Deployment], now: datetime) -> str:
    """Prometheus text for the deployments; groups without a deployment in 30 days are left out."""
    recent = [d for d in deployments if now - d.merged_at <= WINDOW]
    groups: dict[str, list[Deployment]] = {"all": recent}
    for d in recent:
        groups.setdefault(d.app, []).append(d)
    lines = [
        "# TYPE outcome_fruehlux_lead_time_last_seconds gauge",
        "# TYPE outcome_fruehlux_lead_time_avg30d_seconds gauge",
        "# TYPE outcome_fruehlux_deployments_30d gauge",
        "# TYPE outcome_fruehlux_lead_time_level gauge",
    ]
    for app, items in sorted(groups.items()):
        if not items:
            continue
        last = max(items, key=lambda d: d.merged_at).lead_time
        average = sum((d.lead_time for d in items), timedelta()) / len(items)
        label = f'{{app="{app}"}}'
        lines += [
            f"outcome_fruehlux_lead_time_last_seconds{label} {last.total_seconds():.0f}",
            f"outcome_fruehlux_lead_time_avg30d_seconds{label} {average.total_seconds():.0f}",
            f"outcome_fruehlux_deployments_30d{label} {len(items)}",
            f"outcome_fruehlux_lead_time_level{label} {level(average)}",
        ]
    return "\n".join(lines) + "\n"


def merged_pulls(repository: str, token: str, since: datetime) -> list[dict]:
    """Closed pull requests into main, newest first, until they are older than ``since``."""
    pulls: list[dict] = []
    for page in range(1, 11):
        url = (
            f"https://api.github.com/repos/{repository}/pulls"
            f"?state=closed&base=main&sort=updated&direction=desc&per_page=100&page={page}"
        )
        request = urllib.request.Request(
            url,
            headers={
                "Authorization": f"Bearer {token}",
                "Accept": "application/vnd.github+json",
            },
        )
        with urllib.request.urlopen(request, timeout=30) as response:
            batch = json.load(response)
        pulls += batch
        if len(batch) < 100 or batch[-1]["updated_at"] < since.strftime(
            "%Y-%m-%dT%H:%M:%SZ"
        ):
            break
    return pulls


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    now = datetime.now(UTC)
    pulls = merged_pulls(sys.argv[1], os.environ["GH_TOKEN"], now - WINDOW)
    deployments = [d for d in map(deployment, pulls) if d is not None]
    sys.stdout.write(figures(deployments, now))
    return 0


if __name__ == "__main__":
    sys.exit(main())

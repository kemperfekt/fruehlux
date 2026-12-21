from datetime import UTC, datetime, timedelta

from tools.outcome_lead_time import Deployment, deployment, figures, level

NOW = datetime(2026, 12, 20, 12, 0, tzinfo=UTC)


def pull(ref: str, merged_at: str | None) -> dict:
    return {"head": {"ref": ref}, "merged_at": merged_at}


def test_deployment_from_bot_pull_request() -> None:
    d = deployment(
        pull("bot/dogbot-main-20261220100000-abcdef0", "2026-12-20T10:30:00Z")
    )
    assert d == Deployment(
        "dogbot", datetime(2026, 12, 20, 10, 30, tzinfo=UTC), timedelta(minutes=30)
    )


def test_other_or_unmerged_pull_requests_are_ignored() -> None:
    assert deployment(pull("claude/feature", "2026-12-20T10:30:00Z")) is None
    assert deployment(pull("bot/dogbot-main-20261220100000-abcdef0", None)) is None
    assert deployment({"merged_at": "2026-12-20T10:30:00Z"}) is None


def test_levels_follow_dora_2024() -> None:
    assert level(timedelta(hours=2)) == 4
    assert level(timedelta(days=2)) == 3
    assert level(timedelta(days=10)) == 2
    assert level(timedelta(days=40)) == 1


def test_figures_per_app_and_all_within_30_days() -> None:
    deployments = [
        Deployment("dogbot", NOW - timedelta(days=1), timedelta(minutes=20)),
        Deployment("dogbot", NOW - timedelta(hours=1), timedelta(minutes=40)),
        Deployment("sites", NOW - timedelta(days=2), timedelta(minutes=60)),
        Deployment("sites", NOW - timedelta(days=31), timedelta(days=9)),
    ]
    text = figures(deployments, NOW)
    assert 'outcome_fruehlux_lead_time_last_seconds{app="dogbot"} 2400' in text
    assert 'outcome_fruehlux_lead_time_avg30d_seconds{app="dogbot"} 1800' in text
    assert 'outcome_fruehlux_deployments_30d{app="all"} 3' in text
    assert 'outcome_fruehlux_lead_time_avg30d_seconds{app="sites"} 3600' in text
    assert 'outcome_fruehlux_lead_time_level{app="all"} 4' in text


def test_figures_without_recent_deployments_hold_no_samples() -> None:
    text = figures(
        [Deployment("sites", NOW - timedelta(days=40), timedelta(hours=1))], NOW
    )
    assert all(line.startswith("#") for line in text.strip().splitlines())


def test_figures_carry_only_the_outcome_prefix() -> None:
    text = figures([Deployment("dogbot", NOW, timedelta(minutes=5))], NOW)
    for line in text.strip().splitlines():
        name = line.split()[2] if line.startswith("#") else line.split("{")[0]
        assert name.startswith("outcome_")

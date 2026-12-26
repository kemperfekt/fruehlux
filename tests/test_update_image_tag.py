from tools.update_image_tag import current_tag, is_newer, newest, with_tag

OLD = "main-20261208120000-abcdef0"
NEW = "main-20261209080000-1234567"


def test_newest_picks_latest_timestamp_and_ignores_other_tags() -> None:
    assert newest(["sha-abc", NEW, OLD, "latest", "main-2026-bad"]) == NEW


def test_newest_without_matching_tags() -> None:
    assert newest(["sha-abc", "latest"]) is None


def test_is_newer() -> None:
    assert is_newer(NEW, OLD)
    assert not is_newer(OLD, NEW)
    assert not is_newer(NEW, NEW)
    assert is_newer(OLD, "none")


def test_reads_and_replaces_tag() -> None:
    text = "images:\n  - name: ghcr.io/attentionmatters-dev/dogbot\n    newTag: none\n"
    assert current_tag(text) == "none"
    assert with_tag(text, NEW) == text.replace("none", NEW)


def test_main_requires_repository_and_app(capsys) -> None:  # type: ignore[no-untyped-def]
    from tools.update_image_tag import main

    assert main([]) == 2


def test_main_skips_missing_app(tmp_path, monkeypatch) -> None:  # type: ignore[no-untyped-def]
    from tools.update_image_tag import main

    monkeypatch.chdir(tmp_path)
    assert main(["attentionmatters-dev/sites", "sites"]) == 0

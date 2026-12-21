import pytest

from tools.check_sops_recipients import platform_recipient, wrong_recipients

KEY = "age16fwcpvrrkxfh5f3fsszd6xpqpgpp5yqgryl6m0y4tgvu4v6ztczqcgrtjt"
OLD = "age1h8fpe7esdf42ukl2nglxq6s8q74j76l9th5ul78g76a4vapjn4ms0ygxgh"


def test_reads_the_platform_recipient() -> None:
    config = f"creation_rules:\n  - path_regex: x\n    kms: arn:aws:kms:eu-central-1:1:alias/k\n  - path_regex: y\n    age: {KEY}\n"
    assert platform_recipient(config) == KEY


def test_rejects_two_recipients() -> None:
    with pytest.raises(ValueError):
        platform_recipient(f"age: {KEY}\nage: {OLD}\n")


def test_accepts_file_for_the_platform_key() -> None:
    assert wrong_recipients(f"sops:\n    age:\n        - recipient: {KEY}\n", KEY) == []


def test_flags_file_for_an_old_key() -> None:
    assert wrong_recipients(f"sops:\n    age:\n        - recipient: {OLD}\n", KEY) == [
        OLD
    ]


def test_flags_file_without_recipient() -> None:
    assert wrong_recipients("sops:\n    kms: []\n", KEY) == ["<none>"]

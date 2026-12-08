from pathlib import Path

from tools.check_file_size import LIMIT, is_source, main, too_long


def test_checks_source_files_only() -> None:
    assert is_source("tools/check.sh")
    assert is_source("infra/hetzner/main.tf")
    assert not is_source("README.md")
    assert not is_source("infra/hetzner/.terraform.lock.hcl")


def test_flags_files_beyond_the_limit() -> None:
    assert not too_long("a.py", LIMIT, {})
    assert too_long("a.py", LIMIT + 1, {})


def test_listed_exception_passes() -> None:
    assert not too_long("a.py", LIMIT + 1, {"a.py": "generated"})


def test_main_fails_on_long_file(tmp_path: Path) -> None:
    long_file = tmp_path / "long.py"
    long_file.write_text("x = 1\n" * (LIMIT + 1), encoding="utf-8")
    short_file = tmp_path / "short.py"
    short_file.write_text("x = 1\n", encoding="utf-8")
    assert main([str(long_file)]) == 1
    assert main([str(short_file)]) == 0

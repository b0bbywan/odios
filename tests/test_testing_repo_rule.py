"""odio_testing_repo: on for PR builds (git-describe versions) and alphas."""

import re
import unittest
from pathlib import Path

GROUP_VARS = (
    Path(__file__).resolve().parent.parent / "installer/ansible/group_vars/all/main.yml"
)


def testing_repo_pattern() -> str:
    for line in GROUP_VARS.read_text().splitlines():
        if line.startswith("odio_testing_repo:"):
            match = re.search(r"search\('(.+)'\)", line)
            assert match, line
            return match.group(1)
    raise AssertionError("odio_testing_repo not found")


class TestingRepoRule(unittest.TestCase):
    def setUp(self) -> None:
        self.pattern = testing_repo_pattern()

    def test_enabled(self) -> None:
        for version in (
            "2026.9.0b1-20-g7c1f6c4",
            "2027.2.0a1",
            "2027.2.0a12",
            "2027.2.0a1-3-g0abc123",
        ):
            with self.subTest(version=version):
                self.assertIsNotNone(re.search(self.pattern, version))

    def test_disabled(self) -> None:
        for version in (
            "2027.1.0",
            "2027.1.0b1",
            "2027.1.0rc1",
            "unknown",
            "2027.1.0-beta1",
            "2027.1.0beta2",
            # git describe --always without any reachable tag
            "3fbd7a9",
        ):
            with self.subTest(version=version):
                self.assertIsNone(re.search(self.pattern, version))


if __name__ == "__main__":
    unittest.main()

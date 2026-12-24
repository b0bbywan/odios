"""A tag's release channel: alphas stay out of `latest`."""

import subprocess
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "scripts" / "release-channel.sh"


def channel(tag: str) -> str:
    return subprocess.run(
        [str(SCRIPT), tag], capture_output=True, text=True, check=True
    ).stdout.strip()


class ReleaseChannel(unittest.TestCase):
    def test_alpha_tags(self) -> None:
        for tag in ("2027.2.0a1", "2027.2.0a12"):
            with self.subTest(tag=tag):
                self.assertEqual(channel(tag), "alpha")

    def test_every_other_tag_is_latest(self) -> None:
        for tag in (
            "2027.1.0",
            "2027.1.0b1",
            "2027.1.0rc1",
            "2027.1.0a",
            "2027.1.0-beta1",
            "2027.1.0beta2",
            "3fbd7a9",
        ):
            with self.subTest(tag=tag):
                self.assertEqual(channel(tag), "latest")

    def test_missing_tag_is_an_error(self) -> None:
        result = subprocess.run([str(SCRIPT)], capture_output=True, text=True, check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, "")


if __name__ == "__main__":
    unittest.main()

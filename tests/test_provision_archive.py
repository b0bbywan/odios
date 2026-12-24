"""image-builder: a local release archive is only used when it matches the
SHA256SUMS sitting next to it."""

import hashlib
import subprocess
import tempfile
import unittest
from pathlib import Path

LIB = Path(__file__).resolve().parent.parent / "image-builder" / "lib"


class UseLocalArchive(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self._tmp.name)
        self.archive = self.dir / "odio-dev.tar.gz"
        self.archive.write_bytes(b"archive-bytes")
        self.dest = self.dir / "rootfs-odios.tar.gz"

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def write_sums(self, name: str, content: bytes) -> None:
        digest = hashlib.sha256(content).hexdigest()
        (self.dir / "SHA256SUMS").write_text(f"{digest}  {name}\n")

    def run_copy(self) -> subprocess.CompletedProcess[str]:
        script = (
            f'source "{LIB}/common.sh"; source "{LIB}/provision.sh"; '
            'use_local_archive "$1" "$2"'
        )
        return subprocess.run(
            ["bash", "-euo", "pipefail", "-c", script, "bash", str(self.archive), str(self.dest)],
            capture_output=True,
            text=True,
            check=False,
        )

    def test_matching_archive_is_copied(self) -> None:
        self.write_sums("odio-dev.tar.gz", b"archive-bytes")
        result = self.run_copy()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.dest.read_bytes(), b"archive-bytes")
        self.assertIn("Archive checksum verified", result.stderr)

    def test_corrupt_archive_is_refused(self) -> None:
        self.write_sums("odio-dev.tar.gz", b"other-bytes")
        result = self.run_copy()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("does not match SHA256SUMS", result.stderr)
        self.assertFalse(self.dest.exists())

    def test_missing_sums_file_is_refused(self) -> None:
        result = self.run_copy()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("SHA256SUMS", result.stderr)
        self.assertFalse(self.dest.exists())

    def test_archive_absent_from_sums_is_refused(self) -> None:
        self.write_sums("another-name.tar.gz", b"archive-bytes")
        result = self.run_copy()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("does not match SHA256SUMS", result.stderr)
        self.assertFalse(self.dest.exists())


if __name__ == "__main__":
    unittest.main()

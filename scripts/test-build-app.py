import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


IDENTITY = "0123456789ABCDEF0123456789ABCDEF01234567"
STUB = '''#!/usr/bin/python3
import json, os, pathlib, sys
name = pathlib.Path(sys.argv[0]).name
with open(os.environ["BZKEEB_TEST_LOG"], "a") as log:
    log.write(json.dumps([name, *sys.argv[1:]]) + "\\n")
if name == "pgrep":
    sys.exit(int(os.environ.get("BZKEEB_TEST_PROCESS_STATUS", "1")))
elif name == "security":
    if os.environ.get("BZKEEB_TEST_NO_IDENTITY"):
        print("0 valid identities found")
    else:
        print('  1) 0123456789ABCDEF0123456789ABCDEF01234567 "bzkeeb Local Development"')
elif name == "swift":
    binary = pathlib.Path(".build", sys.argv[sys.argv.index("-c") + 1], "bzkeeb")
    binary.parent.mkdir(parents=True, exist_ok=True)
    binary.write_text("new executable")
elif name == "codesign" and "--verify" in sys.argv:
    sys.exit(int(os.environ.get("BZKEEB_TEST_VERIFY_STATUS", "0")))
'''


class BuildSigningTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        (self.root / "scripts").mkdir()
        (self.root / "Support").mkdir()
        (self.root / "Support/Info.plist").write_text("test plist")
        shutil.copy(Path(__file__).with_name("build-app.sh"), self.root / "scripts/build-app.sh")
        self.binary = self.root / "dist/bzkeeb.app/Contents/MacOS/bzkeeb"
        self.binary.parent.mkdir(parents=True)
        self.binary.write_text("installed executable")
        self.bin_dir = self.root / "bin"
        self.bin_dir.mkdir()
        for name in ["pgrep", "security", "swift", "codesign"]:
            command = self.bin_dir / name
            command.write_text(STUB)
            command.chmod(0o755)
        self.log = self.root / "calls.jsonl"

    def build(self, *args, **overrides):
        environment = dict(os.environ, PATH=f"{self.bin_dir}:/usr/bin:/bin",
                           BZKEEB_TEST_LOG=str(self.log), BZKEEB_SIGNING_IDENTITY="bzkeeb Local Development")
        environment.update(overrides)
        return subprocess.run(["/bin/zsh", str(self.root / "scripts/build-app.sh"), *args],
                              env=environment, capture_output=True, text=True)

    def calls(self):
        return [json.loads(line) for line in self.log.read_text().splitlines()]

    def test_signs_with_persistent_identity_and_verifies_before_success(self):
        result = self.build()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.root / ".build/debug/bzkeeb").is_file())
        signing = [call for call in self.calls() if call[0] == "codesign"]
        self.assertEqual(signing[0][signing[0].index("--sign") + 1], IDENTITY)
        self.assertIn("--verify", signing[1])
        self.assertIn("--strict", signing[1])
        self.assertIn("--display", signing[2])
        self.assertEqual(self.binary.read_text(), "new executable")

    def test_release_uses_optimized_executable_and_persistent_signature(self):
        result = self.build("--release")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.root / ".build/release/bzkeeb").is_file())
        self.assertEqual(self.binary.read_text(), "new executable")
        signing = [call for call in self.calls() if call[0] == "codesign"]
        self.assertIn(IDENTITY, signing[0])
        self.assertIn("--verify", signing[1])

    def test_missing_or_adhoc_identity_never_replaces_installed_app(self):
        for identity in ["-", "missing identity", "0" * 40]:
            with self.subTest(identity=identity):
                result = self.build(BZKEEB_SIGNING_IDENTITY=identity)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(self.binary.read_text(), "installed executable")
        self.assertFalse(any(call[0] in ["swift", "codesign"] for call in self.calls()))

    def test_empty_keychain_stops_before_replacing_installed_app(self):
        result = self.build(BZKEEB_TEST_NO_IDENTITY="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.binary.read_text(), "installed executable")

    def test_verification_failure_is_a_failed_build(self):
        result = self.build(BZKEEB_TEST_VERIFY_STATUS="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn(str(self.root / "dist/bzkeeb.app"), result.stdout)

    def test_running_app_or_failed_process_check_prevents_replacement(self):
        for status in ["0", "3"]:
            with self.subTest(status=status):
                result = self.build(BZKEEB_TEST_PROCESS_STATUS=status)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(self.binary.read_text(), "installed executable")
        self.assertTrue(all(call[0] == "pgrep" for call in self.calls()))


if __name__ == "__main__":
    unittest.main()

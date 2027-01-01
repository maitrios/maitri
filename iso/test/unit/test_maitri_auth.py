"""The installer's maitri sign-in: the staged token reaches the target only on
stdin, and the factory snapshot keeps neither the token nor a mirrorlist that
carries it."""

import os
import shutil
import sys
import tempfile
import types
import unittest
from pathlib import Path
from subprocess import CompletedProcess
from unittest import mock

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "iso/configs/airootfs/usr/share/maitri-iso"))
sys.modules["orchestrator.archinstall_adapter"] = types.ModuleType("orchestrator.archinstall_adapter")

from orchestrator import phases_impl  # noqa: E402

TOKEN = "mtr_0123456789abcdefghijKLMNOP"


class MaitriAuthTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        patch = mock.patch.object(phases_impl, "info")
        patch.start()
        self.addCleanup(patch.stop)

    def test_token_goes_to_the_target_helper_on_stdin(self):
        staged = self.root / "maitri_auth_token"
        staged.write_text(TOKEN + "\n")
        with mock.patch.object(phases_impl.subprocess, "run", return_value=CompletedProcess([], 0)) as run:
            phases_impl.configure_maitri_auth(types.SimpleNamespace(target=self.root, maitri_auth_token_path=staged))
        cmd, kwargs = run.call_args.args[0], run.call_args.kwargs
        self.assertEqual(cmd, ["arch-chroot", str(self.root), "maitri-auth-helper", "store"])
        self.assertEqual(kwargs["input"], TOKEN + "\n")
        self.assertNotIn(TOKEN, " ".join(cmd))

    def test_a_malformed_token_stops_the_install(self):
        staged = self.root / "maitri_auth_token"
        staged.write_text("gho_not_a_maitri_token\n")
        with mock.patch.object(phases_impl.subprocess, "run") as run:
            with self.assertRaises(RuntimeError):
                phases_impl.configure_maitri_auth(types.SimpleNamespace(target=self.root, maitri_auth_token_path=staged))
        run.assert_not_called()

    def test_factory_snapshot_is_signed_out(self):
        lib = self.root / "usr/share/maitri/install/helpers/auth.sh"
        lib.parent.mkdir(parents=True)
        shutil.copy(REPO / "install/helpers/auth.sh", lib)
        (self.root / "etc/maitri/auth").mkdir(parents=True)
        (self.root / "etc/pacman.d").mkdir(parents=True)
        (self.root / "etc/maitri/channel").write_text("edge\n")
        (self.root / "etc/maitri/auth/token").write_text(TOKEN + "\n")
        (self.root / "etc/maitri/auth/orgs").write_text("k7lab\n")
        mirrorlist = self.root / "etc/pacman.d/maitri-mirrorlist"
        mirrorlist.write_text(f"Server = https://maitri:{TOKEN}@pkgs.maitri.k7.dev/edge\n")

        env = {k: v for k, v in os.environ.items() if not k.startswith("MAITRI_AUTH_")}
        with mock.patch.dict(os.environ, env, clear=True):
            phases_impl._scrub_factory_snapshot(self.root)

        self.assertFalse((self.root / "etc/maitri/auth/token").exists())
        self.assertFalse((self.root / "etc/maitri/auth/orgs").exists())
        text = mirrorlist.read_text()
        self.assertNotIn(TOKEN, text)
        self.assertIn("Server = https://github.com/maitrios/maitri-pkgs/releases/download/edge\n", text)


if __name__ == "__main__":
    unittest.main()

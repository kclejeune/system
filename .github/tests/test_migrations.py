"""Exercise the actual Home Manager activation and container pre-start scripts."""

import json
import os
import shutil
import sqlite3
import subprocess
import tempfile
import unittest
from pathlib import Path


class Migration(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.desktop = self.home / ".t3"
        self.worker = self.home / ".t3-worker"
        self.marker = self.home / ".local/state/t3-desktop-migrated"
        self.db = self.worker / "userdata/statev2.sqlite"
        self.db.parent.mkdir(parents=True)
        self.token = self.desktop / "userdata/clerk/clerk-tokens.json"
        self.token.parent.mkdir(parents=True)
        self.token.write_text("fixture")
        self.unit = self.home / "home-files/.config/systemd/user/t3code-worker.service"
        self.unit.parent.mkdir(parents=True)
        self.unit.write_text(f"--base-dir {self.worker}")
        self.conn = sqlite3.connect(self.db)
        self.addCleanup(self.conn.close)
        self.conn.execute("CREATE TABLE orchestration_v2_projection_threads(id)")
        self.conn.execute("INSERT INTO orchestration_v2_projection_threads VALUES (1)")
        self.conn.commit()

    def activate(self, fail_move=False, success=True):
        script = Path(os.environ["T3_SCRIPT"]).read_text()
        if fail_move:
            script = script.replace('"${move[@]}" "$worker" "$desktop"', "false")
        result = subprocess.run(
            ["bash", "-eu"],
            input=script,
            text=True,
            capture_output=True,
            env=dict(os.environ, HOME=str(self.home), oldGenPath=str(self.home)),
            check=False,
        )
        self.assertEqual(result.returncode == 0, success, result.stderr)
        self.assertEqual(self.marker.exists(), success)
        return result.stderr

    def test_busy_retry_and_permissions(self):
        self.conn.execute("BEGIN EXCLUSIVE")
        runtime = self.db.with_name("server-runtime.json")
        runtime.write_text(json.dumps({"pid": os.getpid()}))
        self.assertIn("still running", self.activate(success=False))
        runtime.unlink()
        self.assertIn("SQLite error", self.activate(success=False))
        self.conn.close()
        self.activate()
        self.assertFalse(self.worker.exists())
        self.assertTrue((self.desktop / "userdata/statev2.sqlite").exists())
        self.assertEqual(self.token.read_text(), "fixture")
        self.assertEqual(self.token.stat().st_mode & 0o777, 0o600)
        self.assertEqual(self.token.parent.stat().st_mode & 0o777, 0o700)

    def test_uncheckpointed_wal(self):
        self.conn.execute("PRAGMA journal_mode=WAL")
        self.conn.execute("INSERT INTO orchestration_v2_projection_threads VALUES (2)")
        self.conn.commit()
        # Recreate the database and WAL without shared memory after shutdown.
        wal = self.db.with_name("statev2.sqlite-wal")
        main, log = self.db.read_bytes(), wal.read_bytes()
        self.conn.close()
        self.db.write_bytes(main)
        wal.write_bytes(log)
        self.activate()
        db = sqlite3.connect(self.desktop / "userdata/statev2.sqlite")
        self.addCleanup(db.close)
        self.assertEqual(
            db.execute(
                "SELECT count(*) FROM orchestration_v2_projection_threads"
            ).fetchone(),
            (2,),
        )

    def test_unconfirmed_worker(self):
        self.unit.unlink()
        self.activate()
        self.assertTrue(self.db.exists())

    def test_empty_worker(self):
        self.conn.execute("DELETE FROM orchestration_v2_projection_threads")
        self.conn.commit()
        self.activate()
        self.assertTrue(self.db.exists())

    def test_rollback(self):
        self.activate(fail_move=True, success=False)
        self.assertTrue(self.db.exists())
        self.assertFalse((self.worker / "userdata/clerk").exists())
        self.assertEqual(self.token.read_text(), "fixture")
        self.assertFalse(list(self.home.glob(".t3-desktop-backup.*")))

    def test_symlink(self):
        shutil.rmtree(self.desktop)
        self.desktop.symlink_to(self.worker)
        self.activate(fail_move=True, success=False)
        self.assertTrue(self.desktop.is_symlink())
        self.activate()
        self.assertFalse(self.desktop.is_symlink())
        self.assertTrue((self.desktop / "userdata/statev2.sqlite").exists())


class Backup(unittest.TestCase):
    def test_backup_lifecycle(self):
        script = Path(os.environ["TREK_SCRIPT"]).read_text()
        self.assertIn("cd /var/lib/trek", script)
        script = script.replace("cd /var/lib/trek", "cd .")
        for fresh in (True, False):
            with tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                (root / "data").mkdir()
                (root / "uploads").mkdir()
                db = root / "data/travel.db"
                backup = root / "pre-5.2"
                if not fresh:
                    db.write_text("before")
                    (root / "uploads/.hidden").touch()
                for _ in range(2):
                    subprocess.run(
                        ["bash"], input=script, text=True, cwd=root, check=True
                    )
                    db.write_text("after")
                self.assertEqual(backup.exists(), not fresh)
                if not fresh:
                    self.assertEqual((backup / "data/travel.db").read_text(), "before")
                    self.assertTrue((backup / "uploads/.hidden").exists())


if __name__ == "__main__":
    unittest.main()

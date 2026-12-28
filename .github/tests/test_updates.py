"""Offline regression tests for release selection and grouped PR outputs."""

import io
import json
import os
import runpy
import subprocess
import tempfile
import unittest
from contextlib import redirect_stdout
from datetime import UTC, datetime, timedelta
from pathlib import Path
from unittest.mock import patch

updater = Path(__file__).resolve().parents[1] / "update-packages.py"
api = runpy.run_path(os.environ.get("UPDATER", str(updater)))
scope = api["update"].__globals__
cutoff = datetime(2026, 1, 1, tzinfo=UTC)
old = "2026-01-01T00:00:00Z"
new = "2026-01-01T00:00:01Z"


def release(tag, date=old):
    return {"tag_name": tag, "draft": False, "prerelease": False, "published_at": date}


class Updates(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)

    def test_inheritance(self):
        path = self.root / "packages.toml"
        path.write_text("""
[dev]
cooldown = "1w"
[dev.a]
[dev.b]
cooldown = "0s"
[infra.c]
""")
        groups = api["load_groups"](path)
        self.assertEqual(groups["dev"]["a"]["cooldown"], timedelta(days=7))
        self.assertEqual(groups["dev"]["b"]["cooldown"], timedelta())
        self.assertEqual(groups["infra"]["c"]["cooldown"], api["duration"]("1d24h"))
        with self.assertRaises(ValueError):
            api["duration"]("1w-invalid")

    def test_backports_and_zero_cooldown(self):
        cfg = {"repo": "test/repo", "tag_prefix": "app/v"}
        pages = [
            [release("app/v1.0.0")] * 100,
            [release("app/v2.0.0"), release("app/v3.0.0", new), release("v9.0.0")],
        ]

        def github(url):
            return pages[int(url.split("=")[-1]) - 1]

        with patch.dict(scope, github=github):
            select = api["cooled_version"]
            self.assertEqual(select(cfg, "1.0.0", cutoff), "2.0.0")
            self.assertEqual(select(cfg, "1.0.0", None), "3.0.0")
            self.assertIsNone(select(cfg, "3.0.0", None))

    def test_npm_deprecated_and_missing_dates(self):
        metadata = {
            "dist-tags": {"latest": "4.0.0"},
            "versions": {"2.0.0": {}, "3.0.0": {"deprecated": "broken"}, "4.0.0": {}},
            "time": {"2.0.0": old, "3.0.0": old},
        }
        with patch.dict(scope, run=lambda *_: json.dumps(metadata)):
            self.assertEqual(
                api["cooled_version"]({"npm": "pkg"}, "1.0.0", cutoff), "2.0.0"
            )

    def test_missing_release_and_unrelated_asset(self):
        cfg = {
            "repo": "test/app",
            "tag_prefix": "v",
            "asset_prefix": "app-",
            "license": "LICENSE",
        }
        text = 'version = "1.0.0";\ntarget = "x64"; hash = "old";\nlicenseFile = fetchurl { url = "url"; hash = "old"; }'
        refs = [{"ref": f"refs/tags/v{n}.0.0"} for n in (2, 3)]
        assets = [
            {"name": "other"},
            {"name": "app-x64", "digest": "sha256:" + "a" * 64},
        ]
        responses = [
            subprocess.CompletedProcess([], 0, json.dumps(refs)),
            subprocess.CompletedProcess([], 1, "", "gh: Not Found (HTTP 404)"),
            subprocess.CompletedProcess(
                [], 0, json.dumps(dict(release("v2.0.0"), assets=assets))
            ),
            subprocess.CompletedProcess([], 0, '{"hash":"license"}'),
        ]
        with patch("subprocess.run", side_effect=responses):
            result = api["github_assets"](text, cfg, cutoff)
        self.assertIn('version = "2.0.0"', result)
        self.assertNotIn('"old"', result)
        with (
            patch(
                "subprocess.run",
                return_value=subprocess.CompletedProcess([], 1, "", "HTTP 403"),
            ),
            self.assertRaises(OSError),
        ):
            api["github"]("test", missing_ok=True)

    def test_rebuilt_image_and_validation(self):
        cfg = {"image": "test/app", "platform": "linux/amd64", "repo": "test/app"}
        text = 'image = "docker.io/test/app:1.0.0@sha256:' + "0" * 64 + '";'
        manifest = {
            "digest": "sha256:" + "a" * 64,
            "images": [{"os": "linux", "architecture": "amd64"}],
        }

        def fetch(*args):
            return json.dumps(
                dict(
                    manifest, tag_last_pushed=new if args[-1].endswith("3.0.0") else old
                )
            )

        with patch.dict(
            scope, github_versions=lambda *_: ["3.0.0", "2.0.0"], run=fetch
        ):
            self.assertIn(":2.0.0@", api["docker_hub"](text, cfg, cutoff))
            self.assertIn(":3.0.0@", api["docker_hub"](text, cfg, None))
            with self.assertRaises(ValueError):
                api["docker_hub"](text, dict(cfg, platform="linux/arm64"), cutoff)
            manifest["digest"] = "bad"
            with self.assertRaises(ValueError):
                api["docker_hub"](text, cfg, cutoff)

    def test_annotated_tags(self):
        cfg = {"repo": "test/app", "matching_tags": ["a", "b"]}
        refs = "123 refs/tags/a\n456 refs/tags/a^{}\n456 refs/tags/b"
        with patch.dict(scope, run=lambda *_: refs):
            api["check_tags"](cfg, "1.0.0")
            refs = "123 refs/tags/a"
            with self.assertRaises(ValueError):
                api["check_tags"](cfg, "1.0.0")

    def test_group_title(self):
        changes = [("boat", "1", "2"), ("instabox", "3", "4")]
        self.assertEqual(api["pr_title"]("dev", []), "")
        self.assertEqual(
            api["pr_title"]("dev", changes),
            "build(deps): bump 2 dev packages (boat, instabox)",
        )

    def test_failed_update_restores_edits_and_excludes_row(self):
        output = self.root / "output"
        files = {name: {"file": str(self.root / name)} for name in ("bad", "good")}
        for cfg in files.values():
            Path(cfg["file"]).write_text("local edits")

        def update(name, cfg, path, original):
            path.write_text("changed")
            if name == "bad":
                raise ValueError("fixture failure")
            return "1", "2"

        with (
            patch.dict(scope, update=update),
            patch.dict(os.environ, GITHUB_OUTPUT=str(output)),
            redirect_stdout(io.StringIO()),
        ):
            api["run_group"](files)
        self.assertEqual((self.root / "bad").read_text(), "local edits")
        self.assertIn("title=build(deps): bump good from 1 to 2\n", output.read_text())
        self.assertIn("changed=good\nfailed=bad", output.read_text())
        self.assertIn("| good | 1 | 2 |", output.read_text())


if __name__ == "__main__":
    unittest.main()

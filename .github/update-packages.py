"""Update one package or a configured group and build changed outputs."""

import argparse
import base64
import json
import os
import re
import subprocess
import tomllib
from datetime import UTC, datetime, timedelta
from pathlib import Path

VERSION = r"[0-9]+\.[0-9]+\.[0-9]+"
NIX_VERSION = r'(?m)^\s*version = "([^"]+)";'


def run(*args):
    return subprocess.check_output(args, text=True).strip()


def github(endpoint, *, missing_ok=False):
    result = subprocess.run(
        ["gh", "api", f"repos/{endpoint}"], text=True, capture_output=True, check=False
    )
    if result.returncode:
        if missing_ok and "(HTTP 404)" in result.stderr:
            return None
        raise OSError(result.stderr.strip())
    return json.loads(result.stdout)


def version(value):
    if not re.fullmatch(VERSION, value):
        raise ValueError(f"Expected a stable version, got {value}")
    return tuple(map(int, value.split(".")))


def capture(pattern, text, group=1):
    match = re.search(pattern, text)
    if not match:
        raise ValueError(f"Expected a version matching {pattern}")
    return match[group]


def replace(text, pattern, value):
    matches = list(re.finditer(pattern, text))
    if len(matches) != 1:
        raise ValueError(f"Expected exactly one match for {pattern}")
    start, end = matches[0].span(1)
    return text[:start] + value + text[end:]


def duration(value):
    """Parse elapsed time, using fixed 24-hour days and seven-day weeks."""
    units = {"w": 604800, "d": 86400, "h": 3600, "m": 60, "s": 1}
    if not isinstance(value, str) or not re.fullmatch(r"(?:[0-9]+[wdhms])+", value):
        raise ValueError(f"Invalid cooldown {value!r}. Use e.g. '48h', '1w2d' or '0s'.")
    seconds = sum(int(n) * units[u] for n, u in re.findall(r"([0-9]+)([wdhms])", value))
    return timedelta(seconds=seconds)


def load_groups(path):
    groups = tomllib.loads(path.read_text())
    for packages in groups.values():
        default = duration(packages.pop("cooldown", "48h"))
        for cfg in packages.values():
            cfg["cooldown"] = (
                duration(cfg["cooldown"]) if "cooldown" in cfg else default
            )
    return groups


def eligible(published, cutoff):
    return cutoff is None or datetime.fromisoformat(published) <= cutoff


def github_versions(cfg, current, cutoff):
    """Release pages are not sorted by version, especially with backports."""
    prefix = re.escape(cfg.get("tag_prefix", "v"))
    page = 1
    candidates = set()
    while True:
        releases = github(f"{cfg['repo']}/releases?per_page=100&page={page}")
        for release in releases:
            match = re.fullmatch(rf"{prefix}({VERSION})", release["tag_name"])
            if not match or release["draft"] or release["prerelease"]:
                continue
            if version(match[1]) > version(current) and eligible(
                release["published_at"], cutoff
            ):
                candidates.add(match[1])
        if len(releases) < 100:
            return sorted(candidates, key=version, reverse=True)
        page += 1


def cooled_version(cfg, current, cutoff):
    if "npm" not in cfg:
        return next(iter(github_versions(cfg, current, cutoff)), None)

    url = f"https://registry.npmjs.org/{cfg['npm']}"
    metadata = json.loads(run("curl", "-fsSL", "--retry", "3", url))
    latest = version(metadata["dist-tags"]["latest"])
    candidates = [
        v
        for v, info in metadata["versions"].items()
        if re.fullmatch(VERSION, v)
        and version(current) < version(v) <= latest
        and not info.get("deprecated")
        and metadata["time"].get(v)
        and eligible(metadata["time"][v], cutoff)
    ]
    return max(candidates, key=version, default=None)


def github_assets(text, cfg, cutoff):
    repo = cfg["repo"]
    prefix = cfg["tag_prefix"]
    current = capture(NIX_VERSION, text)
    # A monorepo can have hundreds of unrelated releases between matching tags.
    refs = github(f"{repo}/git/matching-refs/tags/{prefix}")
    pattern = re.compile(rf"refs/tags/{re.escape(prefix)}({VERSION})")
    versions = [m[1] for ref in refs if (m := pattern.fullmatch(ref["ref"]))]
    for latest in sorted(versions, key=version, reverse=True):
        if version(latest) <= version(current):
            return text
        tag = f"{prefix}{latest}"
        release = github(f"{repo}/releases/tags/{tag}", missing_ok=True)
        if release is None:
            continue
        if (
            not release["draft"]
            and not release["prerelease"]
            and eligible(release["published_at"], cutoff)
        ):
            break
    else:
        return text
    assets = {asset["name"]: asset.get("digest") for asset in release["assets"]}
    targets = re.findall(r'target = "([\w-]+)";', text)
    if not targets:
        raise ValueError("Missing platform targets")
    for target in targets:
        digest = assets[cfg["asset_prefix"] + target]
        if not re.fullmatch(r"sha256:[a-f0-9]{64}", digest or ""):
            raise ValueError(f"Missing SHA-256 for {target}")
        sri = "sha256-" + base64.b64encode(bytes.fromhex(digest[7:])).decode()
        text = replace(text, rf'target = "{target}";\s+hash = "([^"]+)"', sri)
    # The license is a separate fetch from the same tag.
    url = f"https://raw.githubusercontent.com/{repo}/{tag}/{cfg['license']}"
    license_hash = json.loads(run("nix", "store", "prefetch-file", "--json", url))[
        "hash"
    ]
    text = replace(
        text,
        r'licenseFile = fetchurl \{\s+url = "[^"]+";\s+hash = "([^"]+)"',
        license_hash,
    )
    return replace(text, NIX_VERSION, latest)


def image_pattern(cfg):
    image = re.escape(cfg["image"])
    return rf'docker\.io/{image}:(({VERSION})@sha256:[0-9a-f]{{64}})"'


def docker_hub(text, cfg, cutoff):
    image = cfg["image"]
    pattern = image_pattern(cfg)
    current = capture(pattern, text, 2)
    for latest in github_versions(cfg, current, cutoff):
        url = f"https://hub.docker.com/v2/repositories/{image}/tags/{latest}"
        manifest = json.loads(run("curl", "-fsSL", "--retry", "3", url))
        # A tag can be rebuilt after the GitHub release was published.
        if eligible(manifest["tag_last_pushed"], cutoff):
            break
    else:
        return text
    digest = manifest["digest"]
    if not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
        raise ValueError("Missing image manifest digest")
    if not any(
        f"{i['os']}/{i['architecture']}" == cfg["platform"] for i in manifest["images"]
    ):
        raise ValueError(f"{image} does not support {cfg['platform']}")
    return replace(text, pattern, f"{latest}@{digest}")


def check_tags(cfg, proposed):
    refs = [f"refs/tags/{tag.format(version=proposed)}" for tag in cfg["matching_tags"]]
    url = f"https://github.com/{cfg['repo']}.git"
    lines = run("git", "ls-remote", "--tags", url, *refs, *(r + "^{}" for r in refs))
    tags = {ref: sha for sha, ref in (line.split() for line in lines.splitlines())}
    # Annotated tags resolve to their peeled commit.
    commits = {tags.get(ref + "^{}", tags.get(ref)) for ref in refs}
    if None in commits or len(commits) != 1:
        raise ValueError(f"Missing or mismatched release tags: {refs}")


def update(name, cfg, path, original):
    strategy = cfg.get("updater", "nix-update")
    cooldown = cfg["cooldown"]
    cutoff = datetime.now(UTC) - cooldown if cooldown else None
    selected = None
    if strategy == "nix-update":
        selected = cooled_version(cfg, capture(NIX_VERSION, original), cutoff)
        if not selected:
            return None
        subprocess.run(
            [
                "nix",
                "run",
                ".#legacyPackages.x86_64-linux.nix-update",
                "--",
                "--flake",
                name,
                "--override-filename",
                str(path),
                *cfg.get("args", []),
                "--version",
                selected,
            ],
            check=True,
        )
        updated = path.read_text()
    else:
        refresh = {"github-assets": github_assets, "docker-hub": docker_hub}
        updated = refresh[strategy](original, cfg, cutoff)
        if updated != original:
            path.write_text(updated)
    if original == updated:
        return None

    def read_version(text):
        if strategy == "docker-hub":
            return capture(image_pattern(cfg), text, 2)
        return capture(NIX_VERSION, text)

    before, after = read_version(original), read_version(updated)
    if selected and after != selected:
        raise ValueError(f"Expected {selected}, got {after}")
    if "matching_tags" in cfg:
        check_tags(cfg, after)
    targets = [f".#{attr}" for attr in cfg.get("build", [name])]
    subprocess.run(["nix", "build", "--no-link", *targets], check=True)
    return before, after


def pr_title(group, changes):
    if not changes:
        return ""
    if len(changes) == 1:
        name, before, after = changes[0]
        return f"build(deps): bump {name} from {before} to {after}"
    names = ", ".join(name for name, _, _ in changes)
    return f"build(deps): bump {len(changes)} {group} packages ({names})"


def package_row(name, cfg, before, after):
    label = (
        f"[{name}](https://github.com/{cfg['repo']}/releases)"
        if "repo" in cfg
        else name
    )
    return f"| {label} | {before} | {after} |"


def run_group(packages, group=None):
    paths, rows, changed, failed = [], [], [], []
    for name, cfg in packages.items():
        path = Path(cfg.get("file", f"pkgs/{name}/package.nix"))
        paths.append(str(path))
        original = None
        print(f"::group::{name}", flush=True)
        try:
            original = path.read_text()
            versions = update(name, cfg, path, original)
            if versions:
                row = package_row(name, cfg, *versions)
                changed.append((name, *versions))
                rows.append(row)
                print(row)
        except (
            OSError,
            ValueError,
            LookupError,
            TypeError,
            subprocess.CalledProcessError,
        ) as error:
            # Restore the pre-run contents, including any local edits.
            if original is not None and (
                not path.exists() or path.read_text() != original
            ):
                path.write_text(original)
            print(f"::error::{name}: {error}")
            failed.append(name)
        finally:
            print("::endgroup::", flush=True)

    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a") as output:
            print("title=" + pr_title(group, changed), file=output)
            print("changed=" + " ".join(name for name, _, _ in changed), file=output)
            print("failed=" + " ".join(failed), file=output)
            for key, values in (("paths", paths), ("rows", rows)):
                print(f"{key}<<EOF", *values, "EOF", sep="\n", file=output)
        # The workflow reports failures after publishing successful updates.
    elif failed:
        raise SystemExit(1)


if __name__ == "__main__":
    groups = load_groups(Path(__file__).with_name("packages.toml"))
    packages = {name: cfg for group in groups.values() for name, cfg in group.items()}
    parser = argparse.ArgumentParser(description=__doc__)
    selection = parser.add_mutually_exclusive_group(required=True)
    selection.add_argument("--group", choices=groups)
    selection.add_argument("--package", choices=packages)
    args = parser.parse_args()
    run_group(
        groups[args.group] if args.group else {args.package: packages[args.package]},
        args.group,
    )

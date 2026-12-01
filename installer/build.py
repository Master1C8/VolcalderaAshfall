#!/usr/bin/env python3
"""Package the verified Ren'Py overlay in the adapted desktop installer shells."""

import argparse
import hashlib
import json
import shutil
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

from prepare_payload import prepare_payload

PROJECT = Path(__file__).resolve().parents[1]
SOURCE = PROJECT / "installer"
CANDIDATE = PROJECT / "build/runtime-no-flags-20261201/candidate"
NAME = "Volcaldera Ashfall Translation Installer"
VERSION = "1.0.1"
DIST = PROJECT / "dist" / f"installer-{VERSION}"
REPOSITORY_URL = "https://github.com/Master1C8/VolcalderaAshfall"


def run(*command, **kwargs):
    subprocess.run(command, check=True, **kwargs)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def package_config(candidate, guards):
    manifest = json.loads((candidate / "candidate.json").read_bytes())
    assert (manifest["steamApp"], manifest["steamBuild"], len(manifest["locales"])) == (5333400, 26499342, 28)
    for path, sha in manifest["payloadSha256"].items():
        assert path.startswith("game/") and digest(candidate / path) == sha, path
        assert Path(path).suffix.lower() in {".rpy", ".otf", ".ttf", ".txt"}, path
    return {
        "schemaVersion": 1,
        "steamApp": 5333400,
        "steamBuild": 26499342,
        "gameVersion": "2026-11-6-1",
        "localeCount": 28,
        "guards": guards,
        "originals": manifest["originalHashesForPatchedPaths"],
        "files": manifest["payloadSha256"],
    }


def resources(destination, config, candidate):
    destination.mkdir(parents=True)
    (destination / "PackageConfig.json").write_text(json.dumps(config, indent=2, sort_keys=True) + "\n")
    for name in sorted(config["files"]):
        file = destination / "Payload" / name
        file.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(candidate / name, file)


def macos(work, config, candidate):
    platform = work / "macos"
    app = platform / (NAME + ".app")
    mac = app / "Contents" / "MacOS"
    mac.mkdir(parents=True)
    shutil.copyfile(SOURCE / "macos/Info.plist", app / "Contents/Info.plist")
    resources(app / "Contents/Resources", config, candidate)
    sources = sorted((SOURCE / "macos").glob("*.swift"))
    binaries = []
    for architecture in ("arm64", "x86_64"):
        binary = work / f"Ashfall-{architecture}"
        run("xcrun", "swiftc", "-swift-version", "6", "-O", "-target", f"{architecture}-apple-macosx14.0",
            *sources, "-o", binary)
        binaries.append(binary)
    run("xcrun", "lipo", "-create", *binaries, "-output", mac / NAME)
    run("codesign", "--force", "--sign", "-", app)
    run("codesign", "--verify", "--deep", "--strict", app)
    archive = work / f"Volcaldera-Ashfall-Installer-macOS-{VERSION}.zip"
    run("ditto", "-c", "-k", "--norsrc", "--keepParent", app, archive)
    return archive


def windows(work, config, candidate):
    platform = work / "windows" / NAME
    resources(platform / "Resources", config, candidate)
    for name in ("install.ps1", "InstallerCore.ps1"):
        shutil.copyfile(SOURCE / "windows" / name, platform / "Resources" / name)
    (platform / "README.txt").write_text(
        "Extract the entire ZIP and open Volcaldera Ashfall Translation Installer.exe.\r\n"
        "Close the game first. Requires Steam demo build 26499342.\r\n"
        "All 28 languages are installed together. Choose a language in the game.\r\n", encoding="ascii")
    obj = work / "InstallerResources.o"
    major, minor, patch = VERSION.split(".")
    run("x86_64-w64-mingw32-windres", f"-DVERSION_MAJOR={major}", f"-DVERSION_MINOR={minor}",
        f"-DVERSION_PATCH={patch}", f'-DVERSION_TEXT="{VERSION}"',
        "Installer.rc", "-O", "coff", "-o", obj, cwd=SOURCE / "windows")
    run("x86_64-w64-mingw32-gcc", "-std=c11", "-O2", "-Wall", "-Wextra", "-Werror", "-municode", "-mwindows",
        SOURCE / "windows/Installer.c", obj, "-o", platform / (NAME + ".exe"),
        "-lcomctl32", "-lshell32", "-lole32", "-luuid")
    archive = work / f"Volcaldera-Ashfall-Installer-Windows-{VERSION}.zip"
    with ZipFile(archive, "x", compression=ZIP_DEFLATED, compresslevel=7) as output:
        for file in sorted(platform.rglob("*")):
            if file.is_file():
                output.write(file, file.relative_to(platform.parent).as_posix())
    return archive


def release_revision():
    def git(*arguments):
        return subprocess.check_output(["git", *arguments], cwd=PROJECT, text=True).strip()

    if git("status", "--porcelain") or git("remote", "get-url", "origin").removesuffix(".git") != REPOSITORY_URL:
        raise ValueError("A release build requires a clean canonical Git checkout")
    return git("rev-parse", "HEAD")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--steam-demo", type=Path, help="clean Steam demo folder containing game/")
    parser.add_argument("--output", type=Path, default=DIST, help="new destination directory")
    parser.add_argument("--release", action="store_true", help="embed the clean checkout revision")
    args = parser.parse_args()
    if args.release and not args.steam_demo:
        parser.error("--release requires --steam-demo")
    revision = release_revision() if args.release else None
    output = args.output.resolve()
    if output.exists() or args.output.is_symlink():
        raise FileExistsError(output)
    if args.steam_demo and output.is_relative_to(args.steam_demo.resolve(strict=True)):
        raise ValueError("Installer output must be outside the Steam demo")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".ashfall-installer-", dir=output.parent) as temporary:
        work = Path(temporary)
        candidate = CANDIDATE
        if args.steam_demo:
            candidate = work / "candidate"
            guards = prepare_payload(args.steam_demo, candidate)
        else:
            inventory = json.loads((PROJECT / "original-game-assets.json").read_bytes())["files"]
            guards = {"game/" + name: inventory[name] for name in ("script_version.txt", "script.rpy", "gui.rpy")}
        config = package_config(candidate, guards)
        # Build Windows first so compiler/resource errors surface before the two Mac builds.
        archives = [windows(work, config, candidate), macos(work, config, candidate)]
        deliver = work / "deliver"
        deliver.mkdir()
        checksums = {}
        for platform, archive in zip(("windows", "macos"), archives):
            if revision:
                with ZipFile(archive, "a", compression=ZIP_DEFLATED) as zipped:
                    zipped.writestr("vnrevival-release.json", json.dumps({
                        "schemaVersion": 1, "gameSlug": "volcaldera-ashfall",
                        "platform": platform, "version": VERSION, "repositoryUrl": REPOSITORY_URL,
                        "sourceCommit": revision, "sourceTreeClean": True,
                    }, indent=2) + "\n")
            size = archive.stat().st_size
            assert size < 100_000_000, (archive.name, size)
            with ZipFile(archive) as zipped:
                assert zipped.testzip() is None, archive.name
                for path, sha in config["files"].items():
                    matches = [n for n in zipped.namelist() if n.endswith("/Resources/Payload/" + path)]
                    assert len(matches) == 1 and hashlib.sha256(zipped.read(matches[0])).hexdigest() == sha, path
            checksums[archive.name] = {"sha256": digest(archive), "bytes": size}
            archive.rename(deliver / archive.name)
        (deliver / "SHA256SUMS.txt").write_text("".join(f"{entry['sha256']}  {name}\n" for name, entry in checksums.items()))
        (deliver / "build-receipt.json").write_text(json.dumps({
            "steamBuild": config["steamBuild"], "locales": config["localeCount"],
            "baseRevision": "f873861f909895e92f0b49091b374b8ac2900e54",
            "candidateManifest": digest(candidate / "candidate.json"), "sourceCommit": revision,
            "artifacts": checksums,
        }, indent=2) + "\n")
        deliver.rename(output)
    print(output)


if __name__ == "__main__":
    main()

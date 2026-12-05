#!/usr/bin/env python3
"""Build the maintained OHOS host on GitHub, then verify and stage HAP + APP."""

import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def run(*args, capture=False):
    result = subprocess.run(args, check=True, text=capture,
                            stdout=subprocess.PIPE if capture else None)
    return result.stdout.strip() if capture else None


def profile_is_unsigned(path):
    text = path.read_text(encoding="utf-8-sig")
    require(not re.search(r"\bsigningConfigs?\b\s*[\"']?\s*:", text),
            f"{path}: remove signing configuration from public source")


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def main():
    require(os.environ.get("GITHUB_ACTIONS") == "true"
            and os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted"
            and os.environ.get("RUNNER_OS") == "Linux"
            and os.environ.get("GITHUB_RUN_ID"),
            "OHOS build runs only on a GitHub-hosted Linux runner")
    root = Path(__file__).resolve().parents[2]
    require(root.is_relative_to(Path(os.environ["GITHUB_WORKSPACE"]).resolve()),
            "Source must be inside GITHUB_WORKSPACE")
    os.chdir(root)
    source_sha = run("git", "rev-parse", "HEAD", capture=True)
    require(source_sha == os.environ["GITHUB_SHA"], "Checkout differs from workflow SHA")
    source_tree = run("git", "rev-parse", "HEAD^{tree}", capture=True)

    sdk = Path(os.environ["HOS_SDK_HOME"])
    sdk_info = json.loads((sdk / "default/sdk-pkg.json").read_text(encoding="utf-8-sig"))
    require(sdk_info["data"]["apiVersion"] == os.environ["OHOS_API_LEVEL"],
            "HarmonyOS SDK API does not match the workflow pin")
    require((sdk / "default/openharmony/toolchains").is_dir(), "Missing OHOS toolchains")
    for tool in ("ohpm", "hvigorw", "node"):
        require(shutil.which(tool), f"Missing tool: {tool}")
    node = Path(shutil.which("node")).resolve()
    require(run(str(node), "--version", capture=True) == "v" + os.environ["OHOS_NODE_VERSION"],
            "Unexpected Node version")
    os.environ["NODE_HOME"] = str(node.parent.parent)
    os.environ["DEVECO_SDK_HOME"] = str(sdk)
    os.environ["OHOS_NDK_HOME"] = str(sdk / "default/openharmony")

    # Stage only tracked custom host sources; local wrappers/caches never enter CI.
    host = Path("ohos")
    require(not host.exists() and not host.is_symlink(), "OHOS staging directory already exists")
    tracked = run("git", "ls-files", "-z", "--", "lifetool_ohos", capture=True).split("\0")
    tracked = [Path(name) for name in tracked if name]
    require(tracked, "No tracked lifetool_ohos sources")
    forbidden = {"build", ".hvigor", "oh_modules", "node_modules",
                 "local.properties", "package.json", "package-lock.json"}
    for source in tracked:
        require(source.is_file() and not source.is_symlink()
                and not forbidden.intersection(source.parts), f"Nonportable OHOS source: {source}")
        destination = host / source.relative_to("lifetool_ohos")
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, destination)
        require(digest(source) == digest(destination), f"Staging changed {source}")
    profile = host / "build-profile.json5"
    profile_is_unsigned(profile)
    # AppScope/app.json5 is intentionally JSON-compatible in this repository.
    app = json.loads((host / "AppScope/app.json5").read_text(encoding="utf-8-sig"))["app"]
    expected = {key: app[key] for key in ("bundleName", "versionName", "versionCode")}
    require(expected["bundleName"] == "com.example.lifetool", "Unexpected OHOS bundle name")
    require(type(expected["versionCode"]) is int and expected["versionCode"] > 0,
            "Invalid source versionCode")
    match = re.search(r"(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?)(?:\+[0-9]+)?\s*$",
                      Path("pubspec.yaml").read_text(encoding="utf-8-sig"))
    require(match and match.group(1) == expected["versionName"],
            "pubspec and AppScope version names must match")
    version = expected["versionName"]

    temporary = Path(os.environ["RUNNER_TEMP"])
    flutter_root = temporary / "lifetool-flutter-ohos"
    require(not flutter_root.exists(), "Flutter destination must start empty")
    run("git", "clone", "--depth", "1", "--branch", os.environ["OHOS_FLUTTER_VERSION"],
        "https://gitcode.com/openharmony-tpc/flutter_flutter.git", str(flutter_root))
    require(run("git", "-C", str(flutter_root), "rev-parse", "HEAD", capture=True)
            == os.environ["OHOS_FLUTTER_COMMIT"], "Flutter tag moved from the pinned commit")
    os.environ["PATH"] = str(flutter_root / "bin") + os.pathsep + os.environ["PATH"]
    os.environ["PUB_CACHE"] = str(temporary / "lifetool-ohos-pub-cache")
    run("flutter", "config", "--no-analytics")
    run("flutter", "config", "--enable-ohos")
    run("flutter", "--version")
    run("flutter", "pub", "get")

    started = time.time_ns()
    # Preserve AppScope's native versionCode, rather than pubspec's Android code.
    options = ["--release", "--target", "lib/main.dart", "--target-platform",
               "ohos-arm64", "--no-codesign", "--build-name", version,
               "--build-number", str(expected["versionCode"])]
    run("flutter", "build", "hap", *options)
    # The wrapper forwards the same ARM64 BuildInfo to assembleApp.
    run("flutter", "build", "app", *options)
    profile_is_unsigned(profile)
    packages = {
        "hap": host / "entry/build/default/outputs/default/entry-default-unsigned.hap",
        "app": host / "build/outputs/default/ohos-default-unsigned.app",
    }
    for kind, path in packages.items():
        require(list(path.parent.glob(f"*.{kind}")) == [path], f"Unexpected {kind} outputs")
        require(path.is_file() and not path.is_symlink() and path.stat().st_size > 0
                and path.stat().st_mtime_ns >= started, f"Missing, linked or stale package: {path}")
    for directory in (Path("build/ohos"), host / "entry/build", host / "build/outputs"):
        for pattern in ("*-signed.hap", "*-signed.app"):
            require(not list(directory.rglob(pattern)), "A signed OHOS output was produced")

    output = Path("dist/ohos")
    output.mkdir(parents=True, exist_ok=False)
    expected_file = temporary / "lifetool-ohos-identity.json"
    expected_file.write_text(json.dumps(expected), encoding="utf-8")
    report_file = output / "OHOS_INSPECTION.json"
    run(sys.executable, "tool/ci/ohos-inspect.py", str(packages["hap"]),
        str(packages["app"]), str(expected_file), str(report_file))
    for kind, path in packages.items():
        shutil.copyfile(path, output / f"LifeTool-{version}-ohos-arm64-unsigned.{kind}")
    facts = {
        "schema": 1, "sourceCommit": source_sha, "sourceTree": source_tree,
        "repository": os.environ["GITHUB_REPOSITORY"],
        "ref": os.environ["GITHUB_REF"], "event": os.environ["GITHUB_EVENT_NAME"],
        "runId": os.environ["GITHUB_RUN_ID"], "runAttempt": os.environ["GITHUB_RUN_ATTEMPT"],
        "workflow": "ohos-ci.yml", "signing": "unsigned",
        "flutterVersion": os.environ["OHOS_FLUTTER_VERSION"],
        "flutterCommit": os.environ["OHOS_FLUTTER_COMMIT"],
        "toolsVersion": os.environ["OHOS_TOOLS_VERSION"],
        "toolsSource": "ErBWs/ohos-sdk release (third-party redistribution)",
        "sdkApi": os.environ["OHOS_API_LEVEL"],
        "nodeVersion": os.environ["OHOS_NODE_VERSION"], **expected,
    }
    (output / "BUILD_INFO-ohos.json").write_text(json.dumps(facts, indent=2) + "\n", encoding="utf-8")
    checksums = [f"{digest(path)}  {path.name}\n" for path in sorted(output.iterdir())]
    (output / "SHA256SUMS-ohos.txt").write_text("".join(checksums), encoding="utf-8")
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
        summary.write(f"LifeTool {version}: unsigned ARM64 HAP + APP verified.\n\n"
                      f"Source: {source_sha}. Run: {facts['runId']}, attempt {facts['runAttempt']}.\n"
                      "Production signing is handled by the private release service.\n")


if __name__ == "__main__":
    main()

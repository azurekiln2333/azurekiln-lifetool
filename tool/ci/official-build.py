"""Build official Flutter targets only on a GitHub-hosted Actions runner."""

from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tarfile


def run(*args: str, **kwargs) -> None:
    print('+ ' + ' '.join(map(str, args)), flush=True)
    subprocess.run(list(map(str, args)), check=True, **kwargs)


def output(*args: str) -> str:
    return subprocess.check_output(list(map(str, args)), text=True).strip()


def require(path: Path) -> Path:
    if not path.exists():
        raise SystemExit(f'Expected build output is missing: {path}')
    return path


def main() -> None:
    if (os.environ.get('GITHUB_ACTIONS') != 'true'
            or os.environ.get('RUNNER_ENVIRONMENT') != 'github-hosted'):
        raise SystemExit('This script runs only on GitHub-hosted Actions runners.')
    target = sys.argv[1]
    if target not in {'validate', 'android', 'linux', 'windows', 'macos', 'ios', 'web'}:
        raise SystemExit(f'Unsupported target: {target}')
    app = Path.cwd()
    sdk = app.parent / 'flutter'
    if output('git', '-C', str(sdk), 'rev-parse', 'HEAD') != os.environ['FLUTTER_COMMIT']:
        raise SystemExit('Flutter SDK revision differs from the workflow pin.')
    flutter = str(require(sdk / 'bin' / ('flutter.bat' if os.name == 'nt' else 'flutter')))
    os.environ['PUB_CACHE'] = str(Path(os.environ['RUNNER_TEMP']) / 'pub-cache')
    run(flutter, '--version')
    run(flutter, 'config', '--no-analytics')
    if target in {'windows', 'linux', 'macos'}:
        run(flutter, 'config', f'--enable-{target}-desktop')
    run(flutter, 'pub', 'get')
    if target == 'validate':
        # Match QFLI's gate: errors and warnings fail; informational SDK
        # deprecations remain visible without forcing an unrelated UI migration.
        run(flutter, 'analyze', '--no-pub', '--no-fatal-infos', 'lib', 'test')
        run(flutter, 'test', '--no-pub', '--reporter', 'expanded')
        return

    match = re.search(r'^version:\s*([^\s#]+)', (app / 'pubspec.yaml').read_text(), re.M)
    if not match:
        raise SystemExit('pubspec.yaml is missing the application version.')
    version = match.group(1)
    arch = os.environ['RUNNER_ARCH'].lower()
    dest = app / 'dist' / target
    dest.mkdir(parents=True, exist_ok=True)
    stem = f'LifeTool-{version}-{target}'
    signing = 'unsigned'

    if target == 'android':
        # The template intentionally ignores wrapper launchers/JARs. Recreate
        # only these tools in RUNNER_TEMP; retain the app's Gradle configuration.
        wrapper = Path(os.environ['RUNNER_TEMP']) / 'lifetool-wrapper'
        run(flutter, 'create', '--no-pub', '--platforms=android',
            '--project-name', 'wrapper_bootstrap', str(wrapper))
        for relative in ('gradlew', 'gradlew.bat', 'gradle/wrapper/gradle-wrapper.jar'):
            source = require(wrapper / 'android' / relative)
            destination = app / 'android' / relative
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, destination)
        (app / 'android' / 'gradlew').chmod(0o755)
        run(flutter, 'build', 'apk', '--release', '--no-pub', '--split-per-abi')
        build_tools = sorted((Path(os.environ['ANDROID_HOME']) / 'build-tools').glob('*'),
                             key=lambda path: tuple(int(x) for x in re.findall(r'\d+', path.name)))
        signer = require(build_tools[-1] / 'apksigner')
        for abi in ('armeabi-v7a', 'arm64-v8a', 'x86_64'):
            apk = require(app / 'build/app/outputs/flutter-apk' / f'app-{abi}-release.apk')
            signature = output(str(signer), 'verify', '--verbose', '--print-certs', str(apk))
            if 'CN=Android Debug' not in signature:
                raise SystemExit(f'{abi}: expected a temporary Android debug certificate.')
            shutil.copy2(apk, dest / f'{stem}-{abi}-debug-signed.apk')
        signing = 'temporary Android debug certificate; not a production signature'
    elif target == 'linux':
        run(flutter, 'build', 'linux', '--release', '--no-pub')
        bundle = require(app / f'build/linux/{arch}/release/bundle')
        require(bundle / 'lifetool')
        with tarfile.open(dest / f'{stem}-{arch}.tar.gz', 'w:gz') as archive:
            archive.add(bundle, arcname='lifetool')
    elif target == 'windows':
        run(flutter, 'build', 'windows', '--release', '--no-pub')
        bundle = require(app / f'build/windows/{arch}/runner/Release')
        require(bundle / 'lifetool.exe')
        require(bundle / 'flutter_windows.dll')
        shutil.make_archive(str(dest / f'{stem}-{arch}'), 'zip', bundle)
    elif target == 'macos':
        run(flutter, 'build', 'macos', '--release', '--no-pub')
        bundle = require(app / 'build/macos/Build/Products/Release/lifetool.app')
        run('codesign', '--force', '--deep', '--sign', '-', str(bundle))
        run('codesign', '--verify', '--deep', '--strict', str(bundle))
        run('ditto', '-c', '-k', '--sequesterRsrc', '--keepParent',
            str(bundle), str(dest / f'{stem}-{arch}-adhoc.zip'))
        signing = 'ad-hoc signature; not notarized'
    elif target == 'ios':
        environment = dict(os.environ, CODE_SIGNING_ALLOWED='NO', CODE_SIGNING_REQUIRED='NO')
        run(flutter, 'build', 'ios', '--release', '--no-pub', '--no-codesign', env=environment)
        bundle = require(app / 'build/ios/iphoneos/Runner.app')
        payload = Path(os.environ['RUNNER_TEMP']) / 'lifetool-ipa' / 'Payload'
        payload.mkdir(parents=True, exist_ok=True)
        shutil.copytree(bundle, payload / 'Runner.app', symlinks=True)
        run('ditto', '-c', '-k', '--keepParent', str(payload),
            str(dest / f'{stem}-arm64-unsigned.ipa'))
        signing = 'unsigned; requires Apple certificate and provisioning for installation'
    elif target == 'web':
        run(flutter, 'build', 'web', '--release', '--no-pub')
        bundle = require(app / 'build/web')
        require(bundle / 'index.html')
        require(bundle / 'main.dart.js')
        shutil.make_archive(str(dest / stem), 'zip', bundle)
        signing = 'not applicable (static web bundle)'

    packages = sorted(path for path in dest.iterdir() if path.is_file())
    if not packages:
        raise SystemExit('The package directory is empty.')
    checksums = {path.name: hashlib.sha256(path.read_bytes()).hexdigest() for path in packages}
    manifest = {
        'repository': os.environ['GITHUB_REPOSITORY'],
        'source_commit': output('git', 'rev-parse', 'HEAD'),
        'source_tree': output('git', 'rev-parse', 'HEAD^{tree}'),
        'workflow_commit': os.environ['GITHUB_SHA'],
        'run_id': os.environ['GITHUB_RUN_ID'],
        'run_attempt': os.environ['GITHUB_RUN_ATTEMPT'],
        'version': version,
        'target': target,
        'runner_os': os.environ['RUNNER_OS'],
        'runner_arch': os.environ['RUNNER_ARCH'],
        'flutter_version': os.environ['FLUTTER_VERSION'],
        'flutter_commit': os.environ['FLUTTER_COMMIT'],
        'resolved_pubspec_lock_sha256': hashlib.sha256((app / 'pubspec.lock').read_bytes()).hexdigest(),
        'signing': signing,
        'sha256': checksums,
    }
    (dest / f'BUILD_INFO-{target}.json').write_text(
        json.dumps(manifest, indent=2) + '\n', encoding='utf-8', newline='\n')
    (dest / f'SHA256SUMS-{target}.txt').write_text(
        ''.join(f'{digest}  {name}\n' for name, digest in checksums.items()), encoding='utf-8', newline='\n')
    with open(os.environ['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as summary:
        summary.write(f'### {target}\n\nSource: `{manifest["source_commit"]}`\n\nSigning: {signing}\n\n')
        summary.write('\n'.join(f'- `{name}`: `{digest}`' for name, digest in checksums.items()) + '\n')


if __name__ == '__main__':
    main()

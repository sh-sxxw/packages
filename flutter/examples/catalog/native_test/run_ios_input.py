#!/usr/bin/env python3
"""Run an explicitly selected native theme or elements XCUITest suite."""

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import time


def run(command, **kwargs):
    return subprocess.run(command, check=True, **kwargs)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--device', required=True, help='Explicit iOS simulator UUID')
    parser.add_argument('--artifacts', required=True, type=Path)
    parser.add_argument('--suite', choices=['theme', 'elements'], default='theme')
    args = parser.parse_args()
    if args.device == 'booted':
        parser.error('Use an explicit simulator UUID, not booted')
    if shutil.which('xcodegen') is None:
        parser.error('XcodeGen is required for this optional native UI test')
    artifacts = args.artifacts.resolve()
    artifacts.mkdir(parents=True, exist_ok=True)
    result_bundle = artifacts / 'NativeInput.xcresult'
    if result_bundle.exists():
        parser.error('Choose a fresh artifacts directory; result bundle already exists')
    project = artifacts / 'project'
    shutil.copytree(Path(__file__).parent / 'ios', project, dirs_exist_ok=True)
    run(['xcodegen', 'generate', '--spec', 'project.yml'], cwd=project)
    if args.suite == 'theme':
        run(['xcrun', 'simctl', 'ui', args.device, 'appearance', 'dark'])
    command = [
        'xcodebuild', '-project', str(project / 'FlutterNativeInputQA.xcodeproj'),
        '-scheme', 'FlutterNativeInputQA',
        '-destination', f'platform=iOS Simulator,id={args.device}',
        '-derivedDataPath', str(artifacts / 'DerivedData'),
        '-parallel-testing-enabled', 'NO', '-resultBundlePath', str(result_bundle),
        '-only-testing:FlutterNativeInputQA/' + ('CatalogNativeInputUITests' if args.suite == 'theme' else 'ElementsNativeInputUITests'),
        'CODE_SIGNING_ALLOWED=NO', 'test',
    ]
    log = artifacts / 'xcodebuild.log'
    changed = False
    started = time.monotonic()
    with log.open('w') as output:
        process = subprocess.Popen(command, stdout=output, stderr=subprocess.STDOUT)
        try:
            while process.poll() is None:
                if time.monotonic() - started > 180:
                    raise TimeoutError('Native UI check exceeded 180 seconds')
                if args.suite == 'theme' and not changed and 'SXXW_NATIVE_SYSTEM_READY' in log.read_text(errors='replace'):
                    run(['xcrun', 'simctl', 'ui', args.device, 'appearance', 'light'])
                    changed = True
                time.sleep(0.2)
        finally:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=15)
    summary = {
        'device': args.device,
        'suite': args.suite,
        'exitCode': process.returncode,
        'nativeOSAppearanceChanged': changed if args.suite == 'theme' else None,
        'textEntry': 'XCUITest typeText through the iOS keyboard, no framework editing-value injection',
        'expectedInput': '中文主题保留123' if args.suite == 'theme' else '中文控件保留123',
        'resultBundle': str(result_bundle),
        'log': str(log),
    }
    (artifacts / 'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2))
    print(json.dumps(summary, ensure_ascii=False))
    if process.returncode or (args.suite == 'theme' and not changed):
        raise SystemExit(process.returncode or 1)


if __name__ == '__main__':
    main()

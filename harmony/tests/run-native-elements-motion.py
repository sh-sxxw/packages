#!/usr/bin/env python3
"""Actual catalog input + bounded API12 render-tree traces; no simulated progress."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import subprocess
import time
from concurrent.futures import ThreadPoolExecutor

spec = importlib.util.spec_from_file_location('native_elements', Path(__file__).with_name('run-native-elements.py'))
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
module.COMPONENTS.append(('glass', 'LiquidGlassTabBar 玻璃主底栏'))


class NativeMotion(module.NativeCatalog):
    def activate(self, node, key, action='click'):
        if not self.args.capture_frames:
            if action == 'click': self.tap(node)
            else:
                left, top, right, bottom = module.bounds(node)
                self.run('shell', 'uitest', 'uiInput', action, str((left + right) // 2), str((top + bottom) // 2))
            return
        origin = time.monotonic()
        def capture(index, delay):
            time.sleep(delay)
            remote = '/data/local/tmp/sxxw-elements-motion-' + key + '-' + str(index) + '.jpeg'
            command = [str(self.args.hdc), '-t', self.args.target, 'shell', 'snapshot_display', '-f', remote,
                       '-w', '640', '-h', '1416']
            started = time.monotonic()
            result = subprocess.run(command, capture_output=True, text=True, timeout=20)
            return remote, {'command': command, 'exitCode': result.returncode, 'stdout': result.stdout, 'stderr': result.stderr,
                            'requestOffsetMs': round((started - origin) * 1000, 3),
                            'elapsedSeconds': round(time.monotonic() - started, 3)}
        with ThreadPoolExecutor(max_workers=3) as pool:
            futures = [pool.submit(capture, index, delay) for index, delay in enumerate([.22, .29, .36])]
            left, top, right, bottom = module.bounds(node)
            self.run('shell', 'uitest', 'uiInput', action, str((left + right) // 2), str((top + bottom) // 2))
            captures = [future.result() for future in futures]
        for remote, entry in captures:
            self.ledger.append(entry)
            self.write('commands.json', self.ledger)
            assert entry['exitCode'] == 0, entry
            destination = self.directory / Path(remote).name
            self.run('file', 'recv', remote, str(destination))
            assert destination.is_file() and destination.read_bytes().startswith(b'\xff\xd8'), 'Native JPEG capture failed: ' + str(entry)

    def trace(self, category, mode):
        key = f'{category}-{mode}'
        self.run('shell', 'rm', '-f', '/data/app/el2/100/base/site.sxxw.themecatalog/cache/elements-motion-trace.json',
                 '/data/app/el2/100/base/site.sxxw.themecatalog/haps/catalog/cache/elements-motion-trace.json')
        self.activate(self.find(node_id={'normal': 'elements-motion-play', 'reverse': 'elements-motion-reverse',
                                        'reduce': 'elements-motion-interrupt'}[mode]), key)
        self.dump(key + '-settled', screenshot=True)
        path = self.directory / (key + '-native-frames.json')
        self.run('file', 'recv', '/data/app/el2/100/base/site.sxxw.themecatalog/haps/catalog/cache/elements-motion-trace.json', str(path))
        trace = json.loads(path.read_text())
        assert trace['category'] == category and trace['action'] == mode, 'stale native trace'
        frames = trace['frames']
        assert len(frames) >= 5 and frames[-1]['elapsedMs'] >= 1700, 'native sampling did not complete'
        assert any(frame['nodes'] for frame in frames), 'target render tree missing'
        changes = {}
        for frame in frames:
            for node in frame['nodes']:
                identity = (node['path'], node['id'], node['type'])
                sample = {name: node.get(name) for name in ['x', 'y', 'widthPx', 'heightPx', 'opacity', 'paint']}
                changes.setdefault(identity, set()).add(json.dumps(sample, sort_keys=True))
        moving = [{'path': path, 'node': node_id, 'type': kind, 'distinctPresentedSamples': len(values)}
                  for (path, node_id, kind), values in changes.items() if len(values) >= 3]
        if mode in ['normal', 'reverse'] and category not in ['secure', 'progress']:
            assert moving, f'No actual intermediate native values for {key}'
        if category == 'glass' and mode == 'reduce':
            assert moving, 'glass reduction arrived before any presented intermediate spring pose'
        def channel_changes(kind, channel, prefix='target', paint=False):
            values = {}
            for frame in frames:
                for node in frame['nodes']:
                    if node['type'] != kind or not node['path'].startswith(prefix): continue
                    value = (node.get('paint') or {}).get(channel) if paint else node.get(channel)
                    if value is not None: values.setdefault(node['id'], set()).add(json.dumps(value, sort_keys=True))
            return max([len(value) for value in values.values()] or [0])
        if mode == 'normal':
            if category in ['button', 'tabbar', 'segmented']:
                assert channel_changes('Text', 'fontColor', paint=True) >= 3, 'label foreground did not actually interpolate: ' + key
            if category == 'icon':
                assert channel_changes('Path', 'stroke', paint=True) >= 3, 'icon foreground did not actually interpolate'
            if category == 'input':
                assert channel_changes('Row', 'borderColor', paint=True) >= 3, 'native input border did not actually interpolate'
            if category == 'skeleton':
                assert channel_changes('Rect', 'x') >= 4, 'shared shimmer did not actually translate'
                assert channel_changes('Rect', 'x', prefix='independent') >= 4, 'independent shimmer did not actually translate'
        if mode == 'reduce':
            tail = [frame for frame in frames if frame['elapsedMs'] >= 700]
            signatures = {json.dumps(frame['nodes'], sort_keys=True) for frame in tail}
            assert len(signatures) == 1, f'native target kept animating after reduceMotion: {key}'
        self.record('actual native render frames: ' + key, frameCount=len(frames), elapsedMs=frames[-1]['elapsedMs'], moving=moving)
        if category in ['dialog', 'sheet'] and mode != 'reverse':
            self.keyboard_back()

    def main(self):
        listing = subprocess.run([str(self.args.hdc), 'list', 'targets', '-v'], capture_output=True, text=True, timeout=10)
        assert listing.returncode == 0 and any(self.args.target in line and 'Connected' in line for line in listing.stdout.splitlines())
        self.run('shell', 'aa', 'force-stop', 'site.sxxw.themecatalog')
        self.run('shell', 'aa', 'start', '-b', 'site.sxxw.themecatalog', '-a', 'ThemeCatalogAbility')
        time.sleep(.5)
        self.dump('index')
        self.click(node_id='open-elements')
        self.api_version = self.run('shell', 'param', 'get', 'const.ohos.apiversion').strip()
        for category in self.args.categories:
            self.component(category)
            self.click(node_id='elements-motion-lab')
            for mode in self.args.modes:
                left, top, right, bottom = module.bounds(self.find(node_id='elements-motion-reduce'))
                reduction = next(node for node in module.nodes(self.last) if node.get('type') == 'Toggle'
                                 and module.bounds(node)[0] >= left and module.bounds(node)[2] <= right
                                 and module.bounds(node)[1] >= top and module.bounds(node)[3] <= bottom)
                if reduction['checked'] == 'true':
                    self.tap(reduction)
                    self.dump('normalize-reduce-motion')
                self.trace(category, mode)
        self.write('summary.json', {'status': 'passed', 'target': self.args.target, 'apiVersion': self.api_version,
                                   'scope': 'actual HDC input and API12 FrameNode geometry/paint/opacity; not model progress',
                                   'checks': self.results})
        print(json.dumps({'status': 'passed', 'checks': len(self.results), 'artifacts': str(self.directory)}, ensure_ascii=False))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--hdc', type=Path, required=True)
    parser.add_argument('--target', required=True)
    parser.add_argument('--hap', type=Path, required=True, help='Already installed HAP; records exact SHA, never installs over a running test')
    parser.add_argument('--categories', nargs='+', choices=['button', 'icon', 'checkbox', 'switch', 'segmented', 'input', 'tabbar', 'skeleton', 'dialog', 'sheet', 'glass'],
                        default=['button', 'icon', 'checkbox', 'switch', 'segmented', 'input', 'tabbar', 'skeleton'])
    parser.add_argument('--modes', nargs='+', choices=['normal', 'reverse', 'reduce'], default=['normal', 'reverse', 'reduce'])
    parser.add_argument('--capture-frames', action='store_true', help='Capture concurrent real native PNGs; request timing is recorded, not assumed capture time')
    parser.add_argument('--artifacts', type=Path, required=True)
    args = parser.parse_args()
    if not args.hdc.is_file() or not args.hap.is_file(): parser.error('HDC/HAP must exist')
    if args.artifacts.exists() and any(args.artifacts.iterdir()): parser.error('Use a fresh artifact directory')
    args.artifacts.mkdir(parents=True, exist_ok=True)
    native = NativeMotion(args)
    native.write('run-config.json', {'target': args.target, 'policy': 'automation', 'redactionPolicy': 'local-demo-only-no-input-text-in-trace',
                                    'artifactDir': str(args.artifacts), 'categories': args.categories, 'modes': args.modes,
                                    'captureFrames': args.capture_frames,
                                    'hapSHA256': hashlib.sha256(args.hap.read_bytes()).hexdigest(),
                                    'scriptSHA256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest()})
    try: native.main()
    except Exception as error:
        native.write('summary.json', {'status': 'failed', 'reason': str(error), 'checks': native.results})
        raise


if __name__ == '__main__': main()

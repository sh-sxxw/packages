#!/usr/bin/env python3
"""Native HDC verification of the API12 glass bar and explicit API26 Tabs preview."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import struct
import subprocess
import time
import zlib

spec = importlib.util.spec_from_file_location('motion_catalog', Path(__file__).with_name('run-native-elements-motion.py'))
motion = importlib.util.module_from_spec(spec)
spec.loader.exec_module(motion)


def png_color_count(path, rectangle, color):
    """Decode uitest's non-interlaced 8-bit RGB(A) PNG using only stdlib."""
    encoded = path.read_bytes()
    assert encoded[:8] == b'\x89PNG\r\n\x1a\n'
    width, height, depth, kind, compression, filtering, interlace = struct.unpack('>IIBBBBB', encoded[16:29])
    assert depth == 8 and kind in [2, 6] and compression == filtering == interlace == 0
    channels = 4 if kind == 6 else 3
    offset, chunks = 8, []
    while offset < len(encoded):
        length = struct.unpack('>I', encoded[offset:offset + 4])[0]
        if encoded[offset + 4:offset + 8] == b'IDAT': chunks.append(encoded[offset + 8:offset + 8 + length])
        offset += length + 12
    raw = zlib.decompress(b''.join(chunks))
    stride, previous, total = width * channels, bytearray(width * channels), 0
    left, top, right, bottom = rectangle
    assert 0 <= left < right <= width and 0 <= top < bottom <= height
    for y in range(bottom):
        start = y * (stride + 1); mode = raw[start]; row = bytearray(raw[start + 1:start + 1 + stride])
        for x in range(stride):
            a, b = row[x - channels] if x >= channels else 0, previous[x]
            c = previous[x - channels] if x >= channels else 0
            prediction = 0
            if mode == 1: prediction = a
            elif mode == 2: prediction = b
            elif mode == 3: prediction = (a + b) // 2
            elif mode == 4:
                p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                prediction = a if pa <= pb and pa <= pc else b if pb <= pc else c
            else: assert mode == 0
            row[x] = (row[x] + prediction) & 255
        if y >= top:
            total += sum(tuple(row[x * channels:x * channels + 3]) == color for x in range(left, right))
        previous = row
    return total


class NativeNavigation(motion.NativeMotion):
    def control(self, node_id):
        scope = self.ensure(node_id=node_id)
        left, top, right, bottom = motion.module.bounds(scope)
        toggle = next(node for node in motion.module.nodes(self.last) if node.get('type') == 'Toggle'
                      and motion.module.bounds(node)[0] >= left and motion.module.bounds(node)[2] <= right
                      and motion.module.bounds(node)[1] >= top and motion.module.bounds(node)[3] <= bottom)
        self.tap(toggle)
        self.dump('control-' + node_id)

    def full_glass(self):
        for _attempt in range(6):
            try:
                bar = self.find(node_id='elements-motion-target-glass')
                _, bar_top, _, bar_bottom = motion.module.bounds(bar)
                _, viewport_top, _, viewport_bottom = motion.module.bounds(self.find(kind='Scroll'))
                if viewport_top < bar_top < bar_bottom < viewport_bottom:
                    return bar
            except AssertionError: pass
            scroll = self.find(kind='Scroll')
            left, top, right, bottom = motion.module.bounds(scroll)
            self.swipe(right - 25, bottom - 150, right - 25, top + 250)
        raise AssertionError('Glass bar is not fully visible')

    def glass_buttons(self):
        left, top, right, bottom = motion.module.bounds(self.full_glass())
        buttons = [node for node in motion.module.nodes(self.last) if node.get('type') == 'Button'
                   and motion.module.bounds(node)[0] >= left and motion.module.bounds(node)[2] <= right
                   and motion.module.bounds(node)[1] >= top and motion.module.bounds(node)[3] <= bottom]
        assert len(buttons) == 3, f'Expected three native semantic buttons, got {len(buttons)}'
        return sorted(buttons, key=lambda node: motion.module.bounds(node)[0])

    def status(self):
        value = self.ensure(node_id='elements-glass-status')['text']
        match = re.fullmatch(r'当前：(.+)，操作 (\d+) 次', value)
        assert match, value
        return match.group(1), int(match.group(2))

    def reset_trace(self):
        self.run('shell', 'rm', '-f', '/data/app/el2/100/base/site.sxxw.themecatalog/haps/catalog/cache/elements-motion-trace.json')

    def read_trace(self, key, require_motion=False):
        destination = self.directory / (key + '-native-frames.json')
        self.run('file', 'recv', '/data/app/el2/100/base/site.sxxw.themecatalog/haps/catalog/cache/elements-motion-trace.json', str(destination))
        trace = json.loads(destination.read_text())
        assert trace['category'] == 'glass' and trace['action'] == 'pointer', 'stale trace'
        assert len(trace['frames']) >= 5 and trace['frames'][-1]['elapsedMs'] >= 1700
        touches = trace['touches']
        assert len(touches) >= 2, 'native touch observer did not receive terminal sequence'
        timestamps = [touch.get('nativeTimestamp') for touch in touches]
        assert all(isinstance(value, (int, float)) and value >= 0 for value in timestamps), 'native event timestamp unavailable on this device'
        assert timestamps == sorted(timestamps), 'native timestamps moved backwards'
        duration_ms = (timestamps[-1] - timestamps[0]) / 1e6
        observed_ms = touches[-1]['sampledAtMs'] - touches[0]['sampledAtMs']
        sampled = [touch['sampledAtUptimeNs'] for touch in touches]
        assert sampled == sorted(sampled), 'monotonic sampler moved backwards'
        # Dispatch can queue callbacks. Compare absolute values in the same
        # monotonic clock domain; wall-clock intervals can be adjusted by OS/NTP.
        queue_ms = [(sample - stamp) / 1e6 for sample, stamp in zip(sampled, timestamps)]
        assert all(value >= -2 for value in queue_ms), 'touch timestamp lies after same-domain sampling'
        assert all(value < sample / 1e6 * .1 for value, sample in zip(queue_ms, sampled)), 'timestamp/sampler clock units disagree'
        samples = {}
        for frame in trace['frames']:
            for node in frame['nodes']:
                if node['type'] == 'Column':
                    samples.setdefault(node['id'], set()).add((node['x'], node['y'], json.dumps(node.get('paint'), sort_keys=True)))
        moving = max([len(values) for values in samples.values()] or [0])
        if require_motion: assert moving >= 3, 'press/drag did not change any actual native content geometry'
        return {'frameCount': len(trace['frames']), 'nativeTouchSamples': len(touches), 'nativeDurationMs': duration_ms,
                'wallDurationMs': observed_ms, 'monotonicSamplingDurationMs': (sampled[-1] - sampled[0]) / 1e6,
                'dispatchDelayMs': queue_ms, 'distinctContentSamples': moving}

    def glass(self):
        self.component('glass')
        initial = self.status()
        self.reset_trace()
        self.activate(self.glass_buttons()[2], 'glass-tap')
        self.dump('glass-tap-settled', screenshot=True)
        assert self.status() == ('我的', initial[1] + 1)
        details = self.read_trace('glass-tap', require_motion=True)
        self.record('glass tap commits one host request with real native spring frames and nanosecond timestamps', **details)

        self.reset_trace()
        self.activate(self.glass_buttons()[2], 'glass-hold-reselect', action='longClick')
        self.dump('glass-hold-reselect-settled', screenshot=True)
        assert self.status() == ('我的', initial[1] + 2), 'hold/reselect delivered more than one request'
        details = self.read_trace('glass-hold-reselect', require_motion=True)
        self.record('glass press/hold and reselect deliver once', **details)

        self.control('elements-glass-accept')
        before = self.status()
        self.reset_trace()
        self.activate(self.glass_buttons()[0], 'glass-rejected')
        self.dump('glass-rejected-settled', screenshot=True)
        assert self.status() == ('我的', before[1] + 1), 'host rejection changed committed value'
        self.read_trace('glass-rejected', require_motion=True)
        self.record('glass refused value returns to host selection without duplicate request')
        self.control('elements-glass-accept')

        buttons = self.glass_buttons()
        first = motion.module.bounds(buttons[0]); last = motion.module.bounds(buttons[2])
        before = self.status(); self.reset_trace()
        self.run('shell', 'uitest', 'uiInput', 'swipe', str((first[0] + first[2]) // 2), str((first[1] + first[3]) // 2),
                 str((last[0] + last[2]) // 2), str((last[1] + last[3]) // 2))
        self.dump('glass-drag-settled', screenshot=True)
        assert self.status() == ('我的', before[1] + 1), 'drag produced multiple commits or wrong edge'
        self.read_trace('glass-drag', require_motion=True)
        self.record('glass drag follows and settles to the physical edge once')

        self.control('elements-glass-rtl')
        before = self.status(); self.reset_trace()
        self.activate(self.glass_buttons()[2], 'glass-rtl')
        self.dump('glass-rtl-settled', screenshot=True)
        assert self.status() == ('发现', before[1] + 1), 'RTL was mirrored more than once'
        self.record('glass RTL reverses logical destinations once')

        self.control('elements-glass-reduce')
        before = self.status(); self.reset_trace()
        self.activate(self.glass_buttons()[0], 'glass-reduced')
        self.dump('glass-reduced-settled', screenshot=True)
        assert self.status() == ('我的', before[1] + 1)
        trace = self.read_trace('glass-reduced')
        data = json.loads((self.directory / 'glass-reduced-native-frames.json').read_text())
        tail = [frame['nodes'] for frame in data['frames'] if frame['elapsedMs'] >= 600]
        assert len({json.dumps(frame, sort_keys=True) for frame in tail}) == 1, 'reduced glass kept animating'
        self.click(node_id='elements-theme-toggle')
        self.dump('glass-dark-reduced', screenshot=True)
        assert self.status() == ('我的', before[1] + 1)
        self.record('glass reduced motion is static; theme update preserves selected value', **trace)

        self.control('elements-glass-active')
        before = self.status(); self.activate(self.glass_buttons()[1], 'glass-inactive')
        self.dump('glass-inactive')
        assert self.status() == before, 'inactive bar emitted a host request'
        self.record('inactive glass isolates interaction')

    def native26(self):
        bundle = 'site.sxxw.elementsglasspreview'
        self.run('shell', 'aa', 'force-stop', bundle)
        self.run('shell', 'aa', 'start', '-b', bundle, '-a', 'NativeGlassAbility')
        time.sleep(.5)
        self.dump('native26-light', screenshot=True)
        self.find('原生玻璃底栏')
        metadata = self.run('shell', 'bm', 'dump', '-n', bundle)
        (self.directory / 'bundle-metadata.txt').write_text(metadata)
        tabs = motion.module.bounds(self.find(node_id='native-glass-tabs'))
        floating = motion.module.bounds(self.find(kind='TabBar'))
        assert floating[0] > tabs[0] and floating[2] < tabs[2] and floating[3] < tabs[3], 'native floating bar did not inset from Tabs'
        self.click('我的')
        assert self.find(node_id='native-glass-status')['text'] == '当前：我的'
        scroll_before = self.find(node_id='native-glass-background-2')['hashcode']
        self.click(node_id='native-glass-theme')
        self.dump('native26-dark', screenshot=True)
        assert self.find(node_id='native-glass-status')['text'] == '当前：我的'
        title = self.find(node_id='native-glass-title-2')
        primary_count = png_color_count(self.directory / f'{self.sequence:03d}-native26-dark.png', motion.module.bounds(title), (236, 236, 243))
        assert primary_count > 20, 'cached tab title did not consume current dark primary color'
        card_primary_count = png_color_count(self.directory / f'{self.sequence:03d}-native26-dark.png', motion.module.bounds(self.find(text='内容示例 1')), (236, 236, 243))
        assert card_primary_count > 20, 'cached card title did not consume current dark primary color'
        scroll_after = self.find(node_id='native-glass-background-2')['hashcode']
        assert scroll_after == scroll_before, 'theme update replaced native page Scroll'
        self.click(node_id='native-glass-floating')
        self.dump('native26-system-standard', screenshot=True)
        assert self.find(node_id='native-glass-status')['text'] == '当前：我的'
        standard = motion.module.bounds(self.find(kind='TabBar'))
        assert standard[0] == tabs[0] and standard[2] == tabs[2], 'standard shell did not return to full Tabs width'
        self.record('explicit API26 native Tabs floats with real insets, returns to standard shell and updates cached page colors',
                    floatingBounds=floating, standardBounds=standard, tabsBounds=tabs, darkTitlePrimaryPixels=primary_count,
                    darkCardPrimaryPixels=card_primary_count, pageScrollBeforeAfter=[scroll_before, scroll_after])

    def supplementary(self):
        self.component('tabbar')
        self.click(node_id='elements-motion-lab')
        self.control('elements-tab-custom-label')
        self.trace('tabbar', 'normal')
        trace = json.loads((self.directory / 'tabbar-normal-native-frames.json').read_text())
        assert any(node['type'] == 'Path' for frame in trace['frames'] for node in frame['nodes']), 'custom label icon absent'
        self.record('composed label builder renders icons and interpolates actual label foreground')

        self.component('tabbar')
        self.click('第二项')
        assert self.find(node_id='elements-tab-status')['text'] == '当前标签：第二项，重选 0 次'
        self.click('第二项')
        assert self.find(node_id='elements-tab-status')['text'] == '当前标签：第二项，重选 1 次'
        self.control('elements-tab-disabled')
        self.click('第一项')
        assert self.find(node_id='elements-tab-status')['text'] == '当前标签：第二项，重选 1 次'
        self.control('elements-tab-disabled')
        self.tap(self.ensure(text='重排标签')); self.dump('tabs-reordered')
        self.component('tabbar')
        assert self.find(node_id='elements-tab-status')['text'].startswith('当前标签：第二项，')
        self.tap(self.ensure(text='修改标签文案')); self.dump('tabs-relabelled')
        self.component('tabbar')
        assert self.find(node_id='elements-tab-status')['text'].startswith('当前标签：第二项更新文案，')
        self.tap(self.ensure(text='切换失配标签')); self.dump('tabs-missing')
        self.component('tabbar')
        assert self.find(node_id='elements-tab-status')['text'].startswith('当前标签：未匹配，')
        self.tap(self.ensure(text='恢复标签示例')); self.dump('tabs-restored', screenshot=True)
        self.component('tabbar')
        assert self.find(node_id='elements-tab-status')['text'].startswith('当前标签：第一项，')
        self.record('tab labels retain stable selection across reorder/relabel, isolate disabled group and retain missing value')

        self.component('skeleton')
        self.click(node_id='elements-motion-lab')
        self.control('elements-skeleton-child-reduce')
        self.control('elements-skeleton-child-inactive')
        self.trace('skeleton', 'normal')
        trace = json.loads((self.directory / 'skeleton-normal-native-frames.json').read_text())
        samples = {}
        for frame in trace['frames']:
            if frame['elapsedMs'] < 250: continue
            for node in frame['nodes']:
                if node['type'] == 'Rect' and node['path'].startswith('target'):
                    samples.setdefault(node['widthPx'], {}).setdefault(node['id'], set()).add(node['x'])
        assert len(samples) == 3, 'expected three different shared skeleton widths'
        widths = sorted(samples)
        maxima = {width: max(len(values) for values in samples[width].values()) for width in widths}
        assert maxima[widths[-1]] >= 4 and maxima[widths[0]] == 1 and maxima[widths[1]] == 1, maxima
        self.record('shared skeleton child reduction/inactivity stop only their own shimmer', actualXSampleCounts=maxima)

        self.component('glass'); self.click(node_id='elements-motion-lab')
        for mode in ['normal', 'reverse', 'reduce']:
            self.trace('glass', mode)
        self.record('glass programmatic spring can reverse and reduce motion mid-flight')

    def tab_removal(self):
        self.component('tabbar')
        self.control('elements-tab-custom-label')
        initial = self.find(node_id='elements-tab-events')['text']
        self.tap(self.ensure(text='删除当前标签')); self.dump('tabs-selected-removed')
        self.component('tabbar')
        assert self.find(node_id='elements-tab-status')['text'].startswith('当前标签：未匹配，')
        assert self.find(node_id='elements-tab-events')['text'] == initial, 'removal forged a selection request'
        assert not any(node.get('text') == '第一项' and node.get('visible') == 'true' for node in motion.module.nodes(self.last)), 'removed label remained'
        self.tap(self.ensure(text='清空标签项目')); self.dump('tabs-empty')
        self.component('tabbar')
        assert self.find(node_id='elements-tab-status')['text'].startswith('当前标签：未匹配，')
        assert self.find(node_id='elements-tab-events')['text'] == initial, 'empty list forged a selection request'
        self.tap(self.ensure(text='恢复标签示例')); self.dump('tabs-restored-from-empty', screenshot=True)
        self.component('tabbar')
        assert self.find(node_id='elements-tab-status')['text'].startswith('当前标签：第一项，')
        assert self.find(node_id='elements-tab-events')['text'] == initial, 'host restoration forged a selection request'
        self.record('selected tab removal, empty list and host restoration remain crash-free and never forge selection')

    def main(self):
        targets = subprocess.run([str(self.args.hdc), 'list', 'targets', '-v'], capture_output=True, text=True, timeout=10)
        assert targets.returncode == 0 and any(self.args.target in line and 'Connected' in line for line in targets.stdout.splitlines())
        self.api_version = self.run('shell', 'param', 'get', 'const.ohos.apiversion').strip()
        if self.args.suite == 'native26': self.native26()
        else:
            self.run('shell', 'aa', 'force-stop', 'site.sxxw.themecatalog')
            self.run('shell', 'aa', 'start', '-b', 'site.sxxw.themecatalog', '-a', 'ThemeCatalogAbility')
            time.sleep(.5); self.dump('index'); self.click(node_id='open-elements')
            if self.args.suite == 'glass': self.glass()
            elif self.args.suite == 'supplementary': self.supplementary()
            else: self.tab_removal()
        self.write('summary.json', {'status': 'passed', 'suite': self.args.suite, 'target': self.args.target, 'apiVersion': self.api_version, 'checks': self.results})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--hdc', type=Path, required=True); parser.add_argument('--target', required=True)
    parser.add_argument('--hap', type=Path, required=True, help='Already installed immutable HAP')
    parser.add_argument('--suite', choices=['glass', 'native26', 'supplementary', 'tab-removal'], required=True)
    parser.add_argument('--capture-frames', action='store_true'); parser.add_argument('--artifacts', type=Path, required=True)
    args = parser.parse_args()
    if not args.hap.is_file() or not args.hdc.is_file(): parser.error('HDC/HAP must exist')
    if args.artifacts.exists() and any(args.artifacts.iterdir()): parser.error('Use a fresh artifact directory')
    args.artifacts.mkdir(parents=True, exist_ok=True)
    native = NativeNavigation(args)
    native.write('run-config.json', {'target': args.target, 'suite': args.suite, 'policy': 'automation',
                                    'redactionPolicy': 'local-demo-only-no-input-text-in-trace', 'artifactDir': str(args.artifacts),
                                    'hapSHA256': hashlib.sha256(args.hap.read_bytes()).hexdigest(), 'scriptSHA256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest()})
    try: native.main()
    except Exception as error:
        native.write('summary.json', {'status': 'failed', 'reason': str(error), 'checks': native.results}); raise


if __name__ == '__main__': main()

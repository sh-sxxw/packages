#!/usr/bin/env python3
"""Bounded HDC checks of the real P1 catalog HAP and actual native render frames."""
import argparse
from collections import Counter
import hashlib
import importlib.util
import json
import math
from pathlib import Path
import re
import subprocess
import struct
import zlib
import time

spec = importlib.util.spec_from_file_location('p0_native', Path(__file__).with_name('run-native-elements.py'))
p0 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(p0)

COMPONENTS = ['radio', 'mixed', 'slider', 'date', 'range', 'popover', 'tooltip', 'progress', 'count', 'input']


def png_rgb_histogram(path, rect):
    """Read only a synthetic native screenshot crop; no image-library dependency."""
    data = path.read_bytes(); assert data[:8] == b'\x89PNG\r\n\x1a\n'
    offset, payload = 8, bytearray()
    while offset < len(data):
        length = struct.unpack('>I', data[offset:offset + 4])[0]
        kind, chunk = data[offset + 4:offset + 8], data[offset + 8:offset + 8 + length]
        offset += length + 12
        if kind == b'IHDR': width, height, depth, color, _, _, interlace = struct.unpack('>IIBBBBB', chunk)
        elif kind == b'IDAT': payload.extend(chunk)
    assert depth == 8 and color in [2, 6] and interlace == 0, 'Unsupported actual screenshot encoding'
    left, top, right, bottom = rect
    assert 0 <= left < right <= width and 0 <= top < bottom <= height
    pixel_size = 3 if color == 2 else 4; stride = width * pixel_size
    filtered = zlib.decompress(payload); offset = 0; previous = bytearray(stride); histogram = Counter()
    for y in range(bottom):
        filter_type = filtered[offset]; row = bytearray(filtered[offset + 1:offset + 1 + stride]); offset += stride + 1
        for x in range(stride):
            a = row[x - pixel_size] if x >= pixel_size else 0
            b, c = previous[x], previous[x - pixel_size] if x >= pixel_size else 0
            if filter_type == 1: row[x] = (row[x] + a) & 255
            elif filter_type == 2: row[x] = (row[x] + b) & 255
            elif filter_type == 3: row[x] = (row[x] + (a + b) // 2) & 255
            elif filter_type == 4:
                estimate = a + b - c; pa, pb, pc = abs(estimate - a), abs(estimate - b), abs(estimate - c)
                row[x] = (row[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
            else: assert filter_type == 0, 'Unsupported native PNG row filter'
        if y >= top:
            histogram.update(tuple(row[x * pixel_size:x * pixel_size + 3]) for x in range(left, right))
        previous = row
    return histogram


class NativeP1(p0.NativeCatalog):
    category = ''
    vp_scale = 1

    def run(self, *args):
        output = super().run(*args)
        if 'uiInput' in args and ('USAGE' in output or 'parameters is incorrect' in output):
            raise AssertionError('Native uiInput rejected the command despite exit zero: ' + output.splitlines()[0])
        return output

    def find(self, text=None, node_id=None, kind=None, tree=None):
        matches = [node for node in p0.nodes(tree or self.last)
                   if (text is None or node.get('text') == text or (node.get('type') == 'Text' and node.get('originalText') == text))
                   and (node_id is None or node.get('id') == node_id)
                   and (kind is None or node.get('type') == kind)
                   and node.get('visible') == 'true' and p0.bounds(node)[3] > p0.bounds(node)[1]]
        if not matches: raise AssertionError(f'No visible native node: text={text}, id={node_id}, type={kind}')
        return matches[0]

    def ensure(self, text=None, node_id=None):
        def actual_matches():
            return [node for node in p0.nodes(self.last)
                    if (text is None or node.get('text') == text or node.get('originalText') == text)
                    and (node_id is None or node.get('id') == node_id)]
        raw = actual_matches()
        if not raw:
            self.seek_gallery_target(node_id, text)
            raw = actual_matches()
        scrolls = [node for node in p0.nodes(self.last) if node.get('type') == 'Scroll' and node.get('visible') == 'true']
        # These three shared controls are at the top of every P1 page. If the
        # native dump omits them while the page is scrolled to feedback, start
        # towards their real location instead of repeating five bottom swipes.
        preferred = 'up' if node_id in ['p1-accept', 'p1-reduce', 'p1-disable'] else 'down'
        if raw and scrolls:
            viewport = max(scrolls, key=lambda node: p0.bounds(node)[3] - p0.bounds(node)[1])
            original = p0.bounds({'bounds': raw[0].get('origBounds') or raw[0]['bounds']})
            if original[1] < p0.bounds(viewport)[1]: preferred = 'up'
        for direction in ['current', preferred, 'down' if preferred == 'up' else 'up']:
            for attempt in range(1 if direction == 'current' else 8):
                try:
                    candidate = self.find(text, node_id)
                    original = p0.bounds({'bounds': candidate.get('origBounds') or candidate['bounds']})
                    root = next((node for node in p0.nodes(self.last) if node.get('type') == 'root' and node.get('bundleName') == 'site.sxxw.themecatalog'), None)
                    full_height = abs(original[1] - p0.bounds(candidate)[1]) <= 1 and abs(original[3] - p0.bounds(candidate)[3]) <= 1
                    if node_id in ['p1-theme', 'p1-back']: full_height = True  # Use the visible header button after native keyboard panning.
                    if full_height and (root is None or p0.bounds(candidate)[3] <= p0.bounds(root)[3] - 24):
                        return candidate
                except AssertionError:
                    pass
                if direction == 'current':
                    break
                scrolls = [node for node in p0.nodes(self.last) if node.get('type') == 'Scroll' and node.get('visible') == 'true']
                assert scrolls, 'No native Scroll available'
                scroll = max(scrolls, key=lambda node: p0.bounds(node)[3] - p0.bounds(node)[1])
                left, top, right, bottom = p0.bounds(scroll)
                travel, center = (bottom - top) * .25, (top + bottom) / 2
                x = round(left + 10 * self.vp_scale)
                if direction == 'up':
                    self.gallery_swipe(x, round(center - travel / 2), x, round(center + travel / 2))
                else:
                    self.gallery_swipe(x, round(center + travel / 2), x, round(center - travel / 2))
        raise AssertionError(f'Cannot reveal {text or node_id}')

    def click_visible(self, text=None, node_id=None):
        target = self.ensure(text, node_id)
        if node_id and target.get('clickable') != 'true':
            prefix = target.get('hierarchy', '') + ','
            buttons = [node for node in p0.nodes(self.last) if node.get('hierarchy', '').startswith(prefix)
                       and node.get('type') == 'Button' and node.get('visible') == 'true']
            if buttons: target = buttons[0]
        self.tap(target)
        self.dump('after-action')

    def component(self, category):
        if self.category:
            self.click_visible(node_id='p1-back')
        self.category = category
        self.click_visible(node_id='p1-open-' + category)
        # The host intentionally keeps appearance between pages; each independent test begins in Light.
        if any(node.get('type') == 'Column' and node.get('backgroundColor', '').upper() == '#FF08080B' for node in p0.nodes(self.last)):
            self.control('p1-theme')

    def control(self, node_id):
        self.click_visible(node_id=node_id)

    def status(self, node_id):
        return self.ensure(node_id=node_id)['text']

    def font_color(self, node):
        found = []
        def visit(value):
            if isinstance(value, dict):
                if value.get('attributes', {}).get('hashcode') == node.get('hashcode'):
                    found.append(value.get('extraAttrs', {}).get('FontColor', ''))
                for child in value.values(): visit(child)
            elif isinstance(value, list):
                for child in value: visit(child)
        visit(self.last)
        colors = re.findall(r'#[0-9A-Fa-f]{8}', found[0] if found else '')
        assert colors, 'No actual native font paint for ' + node.get('text', '')
        return colors[0].upper()

    def ancestor_fill(self, node, expected):
        return any(node.get('hierarchy', '').startswith(parent.get('hierarchy', '') + ',') and parent.get('backgroundColor', '').upper() == expected
                   for parent in p0.nodes(self.last))

    def date_paint(self, dark, trigger_identity, day_identity):
        trigger = self.find('2026-12-03', kind='Text'); month = next(node for node in p0.nodes(self.last) if node.get('text') == '2026-12' and node.get('type') == 'Text' and node.get('visible') == 'true' and self.in_calendar(node, False))
        foreground = '#FFECECF3' if dark else '#FF16181E'
        panel = '#FF0A0A0E' if dark else '#FFFFFFFF'
        assert trigger['hashcode'] == trigger_identity and self.date_button('2026-12-07')['hashcode'] == day_identity, 'theme refresh recreated trigger/day nodes'
        assert self.ancestor_fill(trigger, '#FF141419' if dark else '#FFF5F6F9'), 'actual trigger fill stayed in the previous appearance'
        assert self.font_color(trigger) == foreground and self.font_color(month) == foreground, 'actual trigger/panel text paint stayed in the previous appearance'
        assert self.ancestor_fill(month, panel), 'actual calendar panel fill stayed in the previous appearance'
        assert self.ancestor_fill(trigger, panel), 'actual preview card fill stayed in the previous appearance'

    def in_calendar(self, node, inline):
        prefixes = [candidate.get('hierarchy', '') + ',' for candidate in p0.nodes(self.last)
                    if candidate.get('id') in ['p1-inline-date', 'p1-inline-range']]
        within = any(node.get('hierarchy', '').startswith(prefix) for prefix in prefixes)
        return within if inline else not within

    def calendar_button(self, label, inline=False):
        labels = [node for node in p0.nodes(self.last) if node.get('text') == label and node.get('visible') == 'true' and self.in_calendar(node, inline)]
        assert len(labels) == 1, f'Expected one {"inline" if inline else "popup"} calendar action {label}, got {len(labels)}'
        target = labels[0]
        if target.get('type') != 'Button':
            buttons = [node for node in p0.nodes(self.last) if node.get('type') == 'Button' and target.get('hierarchy', '').startswith(node.get('hierarchy', '') + ',')]
            assert buttons, 'Calendar text has no actual native action button'
            target = max(buttons, key=lambda node: len(node.get('hierarchy', '')))
        return target

    def calendar_action(self, label, inline=False):
        if inline: self.reveal_inline_calendar()
        self.tap(self.calendar_button(label, inline)); self.dump('calendar-action')

    def date_button(self, key, inline=False):
        matches = [node for node in p0.nodes(self.last) if node.get('id', '').endswith('-' + key) and node.get('visible') == 'true' and self.in_calendar(node, inline)]
        assert len(matches) == 1, f'Expected one native date cell {key}, got {len(matches)}'
        return matches[0]

    def date_label(self, key, inline=False):
        button = self.date_button(key, inline); prefix = button.get('hierarchy', '') + ','
        labels = [node for node in p0.nodes(self.last) if node.get('type') == 'Text' and node.get('hierarchy', '').startswith(prefix)
                  and (node.get('text') == str(int(key[-2:])) or node.get('originalText') == str(int(key[-2:])))]
        assert len(labels) == 1, 'Date cell has no single actual drawing Text'
        return labels[0]

    def date_fill(self, key, inline=False):
        return self.date_label(key, inline).get('backgroundColor')

    def ancestor_backdrop(self, node):
        candidates = [parent for parent in p0.nodes(self.last) if node.get('hierarchy', '').startswith(parent.get('hierarchy', '') + ',')
                      and re.fullmatch(r'#FF[0-9A-Fa-f]{6}', parent.get('backgroundColor', ''))]
        assert candidates, 'Actual drawing has no opaque native ancestor backdrop'
        return max(candidates, key=lambda parent: len(parent.get('hierarchy', '')))['backgroundColor']

    def reveal_inline_calendar(self):
        assert self.category in ['date', 'range']
        caption = '同一日历的内联展示；12月10日禁用' if self.category == 'date' else '内联区间复用同一日历与确认语义'
        return self.reveal_gallery_card(['p1-inline-' + self.category], caption)

    def choose_date(self, key, inline=False):
        if inline: self.reveal_inline_calendar()
        self.tap(self.date_button(key, inline))
        self.dump('date-draft')

    def gallery_layout(self, primary_ids, caption, allow_unexposed_caption=False):
        all_nodes = p0.nodes(self.last)
        primary = []
        for node_id in primary_ids:
            matches = [node for node in all_nodes if node.get('id') == node_id]
            assert len(matches) == 1, f'Expected one actual gallery target {node_id}, got {len(matches)}'
            primary.append(matches[0])
        captions = [node for node in all_nodes if node.get('type') == 'Text' and (node.get('text') == caption or node.get('originalText') == caption)]
        if captions:
            assert len(captions) == 1, f'Expected one production caption {caption}, got {len(captions)}'
            caption_node = captions[0]
            paths = [node.get('hierarchy', '').split(',') for node in primary + [caption_node]]
            common = []
            for parts in zip(*paths):
                if len(set(parts)) != 1: break
                common.append(parts[0])
            hierarchy = ','.join(common)
            cards = [node for node in all_nodes if node.get('hierarchy') == hierarchy]
            assert len(cards) == 1 and cards[0].get('type') in ['Column', '__Common__'], 'Target and caption do not resolve to one actual preview card'
            card = cards[0]
        else:
            assert allow_unexposed_caption, f'Expected one production caption {caption}, got 0'
            # uitest may omit a completely offscreen Text's content. Only while
            # positioning, use the actual clipped preview Column ancestor; final
            # PNG verification still requires the exact visible caption and LCA.
            cards = [node for node in all_nodes if node.get('type') == 'Column' and node.get('clip') == 'true'
                     and all(target.get('hierarchy', '').startswith(node.get('hierarchy', '') + ',') for target in primary)]
            assert cards, 'Offscreen target has no actual clipped preview card ancestor'
            card = max(cards, key=lambda node: len(node.get('hierarchy', '')))
            hierarchy = card['hierarchy']; caption_node = None
        scrolls = [node for node in all_nodes if node.get('type') == 'Scroll' and node.get('visible') == 'true' and hierarchy.startswith(node.get('hierarchy', '') + ',')]
        assert scrolls, 'Gallery card has no actual ancestor Scroll viewport'
        scroll = max(scrolls, key=lambda node: len(node.get('hierarchy', '')))
        roots = [node for node in all_nodes if node.get('type') == 'root' and node.get('bundleName') == 'site.sxxw.themecatalog']
        assert roots, 'Gallery has no actual application viewport'
        root = max(roots, key=lambda node: (p0.bounds(node)[2] - p0.bounds(node)[0]) * (p0.bounds(node)[3] - p0.bounds(node)[1]))
        viewport = [max(p0.bounds(scroll)[0], p0.bounds(root)[0]), max(p0.bounds(scroll)[1], p0.bounds(root)[1]),
                    min(p0.bounds(scroll)[2], p0.bounds(root)[2]), min(p0.bounds(scroll)[3], p0.bounds(root)[3])]
        def geometry(node):
            return {'id': node.get('id'), 'type': node.get('type'), 'hierarchy': node.get('hierarchy'),
                    'visible': node.get('visible') == 'true', 'boundsPx': p0.bounds(node),
                    'originalBoundsPx': p0.bounds({'bounds': node.get('origBounds') or node['bounds']}),
                    'originalBoundsSource': 'origBounds' if node.get('origBounds') else 'bounds-no-separate-original'}
        return {'targetIds': primary_ids, 'captionText': caption, 'viewportPx': viewport,
                'viewportBasis': 'intersection of actual ancestor Scroll and bundle root bounds',
                'pixelsPerVp': self.vp_scale, 'card': geometry(card), 'caption': geometry(caption_node) if caption_node is not None else None,
                'targets': [geometry(node) for node in primary]}

    def gallery_fully_visible(self, layout):
        left, top, right, bottom = layout['viewportPx']
        if layout['caption'] is None: return False
        for node in [layout['card'], layout['caption'], *layout['targets']]:
            original, visible = node['originalBoundsPx'], node['boundsPx']
            if not node['visible'] or original[2] <= original[0] or original[3] <= original[1]: return False
            if any(abs(a - b) > 1 for a, b in zip(original, visible)): return False
            if original[0] < left - 1 or original[1] < top - 1 or original[2] > right + 1 or original[3] > bottom + 1: return False
        return True

    def seek_gallery_target(self, node_id, text=None):
        def present():
            return any((node_id is None or node.get('id') == node_id)
                       and (text is None or node.get('text') == text or node.get('originalText') == text)
                       for node in p0.nodes(self.last))
        def viewport_and_marker():
            nodes = p0.nodes(self.last)
            roots = [node for node in nodes if node.get('type') == 'root' and node.get('bundleName') == 'site.sxxw.themecatalog']
            assert roots, 'Target scanning cannot leave the actual catalog bundle'
            scrolls = [node for node in nodes if node.get('type') == 'Scroll' and node.get('visible') == 'true'
                       and any(node.get('hierarchy', '').startswith(root.get('hierarchy', '') + ',') for root in roots)]
            assert scrolls, 'Target scanning has no actual catalog Scroll'
            scroll = max(scrolls, key=lambda node: p0.bounds(node)[3] - p0.bounds(node)[1])
            box = p0.bounds(scroll)
            content = next((node for node in nodes if node.get('hierarchy') == scroll.get('hierarchy', '') + ',0'), None)
            marker = p0.bounds({'bounds': content.get('origBounds') or content['bounds']})[1] - box[1] if content else None
            return box, marker
        if present(): return
        # Completely offscreen custom nodes can also be absent from uitest. Scan
        # only the catalog Scroll in bounded quarter-viewport steps, both ways.
        for direction in [1, -1]:
            for _ in range(8):
                (left, top, right, bottom), before = viewport_and_marker()
                travel = (bottom - top) * .25; center = (top + bottom) / 2; x = left + 10 * self.vp_scale
                self.gallery_swipe(round(x), round(center - direction * travel / 2), round(x), round(center + direction * travel / 2))
                if present(): return
                _, after = viewport_and_marker()
                if before is not None and after is not None and abs(before - after) <= 1: break
        raise AssertionError('Actual native target remains absent after bounded native Scroll search: ' + str(node_id or text))

    def gallery_swipe(self, left, top, right, bottom):
        # Keep this path in the actual Scroll's left content margin: the right
        # margin contains its draggable scrollbar and can invert a correction.
        # Its documented minimum velocity limits inertia. Final real card,
        # target and caption bounds still have to pass the original assertions.
        self.run('shell', 'uitest', 'uiInput', 'swipe', str(left), str(top), str(right), str(bottom), '200')
        time.sleep(.2)
        self.dump('after-gallery-swipe')

    def reveal_gallery_card(self, primary_ids, caption):
        # Every page/appearance starts from its actual control, never a title or a
        # previous inline/Pair scroll position. The whole caption/card must fit too.
        self.seek_gallery_target(primary_ids[0])
        for _ in range(10):
            layout = self.gallery_layout(primary_ids, caption, allow_unexposed_caption=True)
            if self.gallery_fully_visible(layout): return layout
            left, top, right, bottom = layout['viewportPx']
            original = layout['card']['originalBoundsPx']
            assert original[2] - original[0] <= right - left + 1, 'Preview card overflows its actual horizontal viewport: ' + json.dumps(layout)
            assert original[3] - original[1] <= bottom - top + 1, 'Preview card is taller than the actual viewport; a clipped image cannot pass: ' + json.dumps(layout)
            if original[1] < top:
                overflow, direction = top - original[1], 1
            elif original[3] > bottom:
                overflow, direction = original[3] - bottom, -1
            else:
                raise AssertionError('Actual target/caption clips inside an otherwise visible card: ' + json.dumps(layout))
            travel = min(max(overflow, 24 * self.vp_scale), (bottom - top) * .3)
            center, x = (top + bottom) / 2, left + 10 * self.vp_scale
            self.gallery_swipe(round(x), round(center - direction * travel / 2), round(x), round(center + direction * travel / 2))
        raise AssertionError('Cannot reveal the complete actual gallery card: ' + json.dumps(layout))

    def gallery(self):
        primary = {
            'radio': (['p1-radio'], '单选与重选独立，程序更新无用户事件'),
            'mixed': (['p1-motion-target-mixed'], '未选 → 选中 → 混合 → 未选；禁用项不回调'),
            'slider': (['p1-motion-target-slider'], '0/3/6/9/10 网格，拖动预览，拒绝后归回宿主'),
            'date': (['p1-motion-target-date'], '组件面板160/120，确认前只改草稿'),
            'range': (['p1-motion-target-range'], '倒序重设起点，不跨禁用日，取消保留提交值'),
            'popover': (['p1-popover'], '自然测量、翻转、键盘避让；无额外Menu动画'),
            'tooltip': (['p1-tooltip'], '点击可打开，不依赖悬停；Esc/外点关闭'),
            'progress': (['p1-motion-target-progress', 'p1-progress-ring'], '确定值160ms续接，不定状态减少动画仍可见'),
            'count': (['p1-count', 'p1-dot'], '计数与dot独立，零值隐藏只影响角标本身'),
            'input': (['p1-number-input'], '规范串与展示分离，组合输入原样保留')}
        additional = {
            'date': (['p1-inline-date'], '同一日历的内联展示；12月10日禁用', 'date-inline'),
            'range': (['p1-inline-range'], '内联区间复用同一日历与确认语义', 'range-inline'),
            'input': (['p1-input-pair'], '240 + 8 + 96，不足宽度整块换行，两个编辑对象独立', 'input-pair')}
        images = []
        def capture(ids, caption, name):
            self.reveal_gallery_card(ids, caption)
            self.dump(name, screenshot=True)
            # Re-read geometry from the dump paired with this PNG, not the earlier
            # positioning attempt. Save failed visibility evidence before asserting.
            layout = self.gallery_layout(ids, caption)
            layout['image'] = f'{self.sequence:03d}-{name}.png'
            layout['fullCardVisible'] = self.gallery_fully_visible(layout)
            images.append(layout); self.write('gallery-layout.json', {'requestedCategories': categories, 'images': images})
            assert layout['fullCardVisible'], 'Captured PNG does not show its complete actual target/card/caption: ' + json.dumps(layout)
        categories = self.args.gallery_categories.split(',')
        assert categories and len(set(categories)) == len(categories) and all(category in COMPONENTS for category in categories)
        for category in categories:
            self.component(category)
            ids, caption = primary[category]
            for appearance in ['light', 'dark']:
                capture(ids, caption, category + '-' + appearance)
                if category in additional:
                    extra_ids, extra_caption, name = additional[category]
                    capture(extra_ids, extra_caption, name + '-' + appearance)
                self.click_visible(node_id='p1-theme')
                self.reveal_gallery_card(ids, caption)
        expected = sum(4 if category in additional else 2 for category in categories)
        assert len(images) == expected and all(image['fullCardVisible'] for image in images)
        self.record(f'{expected} actual P1 gallery PNGs contain complete production targets, preview cards and captions in their real Scroll viewport',
                    images=len(images), layoutEvidence='gallery-layout.json')

    def mixed_disabled(self):
        self.component('mixed')
        for appearance in ['light', 'dark']:
            self.reveal_gallery_card(['p1-motion-target-mixed'], '未选 → 选中 → 混合 → 未选；禁用项不回调')
            self.dump('mixed-disabled-' + appearance, screenshot=True)
            label = self.find('禁用混合态', kind='Text')
            buttons = [node for node in p0.nodes(self.last) if node.get('type') == 'Button' and label.get('hierarchy', '').startswith(node.get('hierarchy', '') + ',')]
            button = max(buttons, key=lambda node: len(node.get('hierarchy', '')))
            assert button.get('enabled') == 'false', 'Opacity correction removed the native disabled gate'
            foreground = self.font_color(label); expected = tuple(int(foreground[index:index + 2], 16) for index in [3, 5, 7])
            image = self.directory / f'{self.sequence:03d}-mixed-disabled-{appearance}.png'
            histogram = png_rgb_histogram(image, p0.bounds(label))
            matching = sum(count for rgb, count in histogram.items() if all(abs(a - b) <= 2 for a, b in zip(rgb, expected)))
            evidence = {'appearance': appearance, 'image': image.name, 'labelBounds': p0.bounds(label),
                        'nativeForeground': foreground, 'disabledButtonOpacity': button.get('opacity'),
                        'nativeEnabled': button.get('enabled'), 'sourceRolePixelCount': matching,
                        'dominantRGB': [{'color': '#%02X%02X%02X' % rgb, 'pixels': count} for rgb, count in histogram.most_common(8)]}
            self.write('mixed-disabled-' + appearance + '-pixels.json', evidence)
            assert matching >= 100, 'Native disabled opacity applied an extra fade to the dedicated contentDisabled role: ' + json.dumps(evidence)
            self.record('actual disabled Mixed uses the dedicated foreground without an extra native alpha in ' + appearance, **evidence)
            self.control('p1-theme')

    def calendar_disabled(self):
        rgb = lambda color: tuple(int(color[index:index + 2], 16) for index in [3, 5, 7])
        def pixel_check(name, node, foreground, backdrop, crop, opacity):
            image = self.directory / f'{self.sequence:03d}-{name}.png'
            expected = tuple(round(background + (value - background) * opacity) for value, background in zip(rgb(foreground), rgb(backdrop)))
            histogram = png_rgb_histogram(image, crop)
            matching = sum(count for actual, count in histogram.items() if all(abs(a - b) <= 2 for a, b in zip(actual, expected)))
            evidence = {'image': image.name, 'crop': crop, 'sourceColor': foreground, 'nativeBackdrop': backdrop,
                        'expectedOpacity': opacity, 'expectedCompositeRGB': expected, 'matchingPixels': matching,
                        'dominantRGB': [{'color': '#%02X%02X%02X' % value, 'pixels': count} for value, count in histogram.most_common(6)]}
            self.write(name + '-pixels.json', evidence)
            assert matching >= 100, 'Calendar native disabled alpha differs from the shared visual opacity: ' + json.dumps(evidence)
            self.record('actual calendar disabled drawing uses one explicit alpha in ' + name, **evidence)
        self.component('date')
        for appearance in ['light', 'dark']:
            self.reveal_gallery_card(['p1-inline-date'], '同一日历的内联展示；12月10日禁用')
            name = 'calendar-day-disabled-' + appearance; self.dump(name, screenshot=True)
            button = self.date_button('2026-12-10', True); label = self.date_label('2026-12-10', True)
            assert button.get('enabled') == 'false' and abs(float(button.get('opacity')) - .3) < .0001
            pixel_check(name, label, self.font_color(label), self.ancestor_backdrop(label), p0.bounds(label), .3)
            self.control('p1-theme')
        self.component('range')
        for appearance in ['light', 'dark']:
            self.control('p1-motion-target-range'); self.choose_date('2026-12-06')
            button = self.calendar_button('确认区间')
            assert button.get('enabled') == 'false' and abs(float(button.get('opacity')) - .3) < .0001
            name = 'calendar-footer-disabled-' + appearance; self.dump(name, screenshot=True)
            label = next(node for node in p0.nodes(self.last) if node.get('type') == 'Text' and node.get('text') == '确认区间' and node.get('hierarchy', '').startswith(button.get('hierarchy', '') + ','))
            box = p0.bounds(label); middle = (box[1] + box[3]) / 2
            crop = [round(box[0] + 8 * self.vp_scale), round(middle - 3 * self.vp_scale), round(box[0] + 12 * self.vp_scale), round(middle + 3 * self.vp_scale)]
            pixel_check(name, label, label['backgroundColor'], self.ancestor_backdrop(label), crop, .3)
            self.calendar_action('取消区间'); self.control('p1-theme')

    def final_preview(self):
        self.component('mixed')
        caption = '未选 → 选中 → 混合 → 未选；禁用项不回调'
        self.reveal_gallery_card(['p1-motion-target-mixed'], caption)
        self.dump('final-light-mixed', screenshot=True)
        layout = self.gallery_layout(['p1-motion-target-mixed'], caption)
        assert self.gallery_fully_visible(layout)
        self.write('final-preview-layout.json', layout)
        self.record('ordinary fresh Light/Mixed P1 app remains open with a complete card and manual animation controls')

    def selection(self):
        self.component('radio')
        self.click_visible('选项二')
        assert self.status('p1-radio-state') == '当前 second · 选择 1 · 重选 0'
        assert self.find('second', kind='Radio').get('checked') == 'true'
        self.click_visible('选项二')
        assert self.status('p1-radio-state') == '当前 second · 选择 1 · 重选 1'
        self.control('p1-accept')
        self.click_visible('选项一')
        assert self.status('p1-radio-state') == '当前 second · 选择 2 · 重选 1'
        assert self.find('second', kind='Radio').get('checked') == 'true' and self.find('first', kind='Radio').get('checked') == 'false'
        self.control('p1-disable')
        self.click_visible('选项一')
        assert self.status('p1-radio-state') == '当前 second · 选择 2 · 重选 1'
        self.control('p1-disable'); self.control('p1-accept')
        self.click_visible('程序切换选项')
        self.click_visible('重排选项')
        assert self.status('p1-radio-state') == '当前 first · 选择 2 · 重选 1'
        self.record('radio change/reselect, rejected host value, disabled and silent program/reorder')
        self.component('mixed')
        for index, state in enumerate(['unchecked', 'checked', 'mixed'], 1):
            self.control('p1-motion-target-mixed')
            assert self.status('p1-mixed-state') == f'状态 {state} · 操作 {index}'
        self.control('p1-accept'); self.control('p1-motion-target-mixed')
        assert self.status('p1-mixed-state') == '状态 mixed · 操作 4'
        self.control('p1-disable'); self.control('p1-motion-target-mixed')
        assert self.status('p1-mixed-state') == '状态 mixed · 操作 4'
        self.control('p1-disable'); self.control('p1-accept')
        self.dump('mixed-rejected-disabled', screenshot=True)
        self.record('mixed checkbox cycles unchecked/checked/mixed and preserves controlled refusal')

    def slider(self):
        self.component('slider')
        scope = self.ensure(node_id='p1-motion-target-slider')
        left, top, right, bottom = p0.bounds(scope)
        self.run('shell', 'uitest', 'uiInput', 'swipe', str(round(left + (right - left) * .3)), str(round(top + 20 * self.vp_scale)), str(right - 8), str(round(top + 20 * self.vp_scale)))
        self.dump('slider-drag', screenshot=True)
        state = self.status('p1-slider-state')
        match = re.fullmatch(r'值 (.+) · 开始 (\d+) · 变化 (\d+) · 结束 (\d+) · 取消 (\d+)', state)
        assert match and match[1] == '10' and int(match[2]) == int(match[4]) == 1 and int(match[3]) >= 1 and int(match[5]) == 0, state
        before = [int(match[i]) for i in range(2, 6)]
        self.run('shell', 'uitest', 'uiInput', 'keyEvent', '2014')
        self.dump('slider-key-left')
        state = self.status('p1-slider-state')
        assert state.startswith('值 9 ·'), 'last short keyboard segment did not go 10 -> 9: ' + state
        self.control('p1-accept')
        scope = self.ensure(node_id='p1-motion-target-slider'); left, top, right, bottom = p0.bounds(scope)
        self.run('shell', 'uitest', 'uiInput', 'click', str(left + 8), str(round(top + 20 * self.vp_scale)))
        self.dump('slider-refused', screenshot=True)
        assert self.status('p1-slider-state').startswith('值 9 ·'), 'refused slider changed host value'
        self.control('p1-accept')
        before = self.status('p1-slider-state').split(' · ', 1)[1]
        self.click_visible('程序更新滑杆')
        assert self.status('p1-slider-state').split(' · ', 1)[1] == before
        self.record('native slider drag is one gesture, keyboard uses adjacent grid and program values stay silent')

    def slider_endpoint(self):
        self.component('slider'); self.control('p1-slider-wide')
        scope = self.ensure(node_id='p1-motion-target-slider')
        left, top, right, _ = p0.bounds(scope)
        midline = round(top + 20 * self.vp_scale)
        self.run('shell', 'uitest', 'uiInput', 'swipe', str(left + 4), str(midline), str(right - 2), str(midline))
        self.dump('slider-asymmetric-touch-endpoint', screenshot=True)
        assert self.status('p1-slider-state').startswith('值 1 ·'), 'dragging to the right must reach the exact asymmetric maximum'
        self.control('p1-slider-wide')
        self.record('native pointer drag reaches the exact asymmetric slider maximum')

    def slider_state(self):
        text = self.status('p1-slider-state')
        match = re.fullmatch(r'值 (.+) · 开始 (\d+) · 变化 (\d+) · 结束 (\d+) · 取消 (\d+)', text)
        assert match, text
        return match[1], [int(match[index]) for index in range(2, 6)]

    def slider_wide_discrete(self):
        self.component('slider')
        self.control('p1-slider-wide')
        self.control('p1-slider-wide-step')
        left, top, right, _ = p0.bounds(self.ensure(node_id='p1-motion-target-slider'))
        midline = round(top + 20 * self.vp_scale)
        self.run('shell', 'uitest', 'uiInput', 'swipe', str(left + 4), str(midline), str(right - 2), str(midline))
        self.dump('wide-discrete-max')
        value, counts = self.slider_state()
        assert value == '1', value
        for index, (key, expected) in enumerate([('2014', '-1'), ('2014', '-4'), ('2015', '-1'), ('2015', '1')], start=1):
            self.run('shell', 'uitest', 'uiInput', 'keyEvent', key)
            self.dump(f'wide-discrete-step-{index}', screenshot=index in (1, 4))
            value, current = self.slider_state()
            assert value == expected, f'wide discrete keyboard step {index}: {value} != {expected}'
            assert current == [counts[0]+index, counts[1]+index, counts[2]+index, counts[3]], current
        self.control('p1-slider-wide')
        self.record('native wide discrete slider walks 1, -1, -4, -1, 1 with one event sequence per arrow')

    def slider_same_sign(self):
        # Exact rational grid -M + index*M/8 (M = f64 max), rounded once
        # to binary64 independently of the Slider implementation.
        ticks = ['ffefffffffffffff', 'ffebffffffffffff', 'ffe7ffffffffffff',
                 'ffe3ffffffffffff', 'ffdfffffffffffff']
        self.component('slider')
        self.control('p1-slider-same-sign')
        assert self.slider_state() == (f'f64:{ticks[0]}', [0, 0, 0, 0])
        left, top, right, _ = p0.bounds(self.ensure(node_id='p1-motion-target-slider'))
        midline = round(top + 20 * self.vp_scale)
        self.run('shell', 'uitest', 'uiInput', 'swipe', str(left + 4), str(midline), str(right - 2), str(midline))
        self.dump('slider-same-sign-max', screenshot=True)
        value, counts = self.slider_state()
        assert value == f'f64:{ticks[-1]}', f'native pointer missed the exact endpoint: {value}'
        assert counts[0] == counts[2] == 1 and counts[1] >= 1 and counts[3] == 0, counts
        steps = [('2014', tick) for tick in ticks[-2::-1]] + [('2015', tick) for tick in ticks[1:]]
        for index, (key, expected) in enumerate(steps, 1):
            self.run('shell', 'uitest', 'uiInput', 'keyEvent', key)
            self.dump(f'slider-same-sign-key-{index}', screenshot=index in (1, 4, 8))
            value, current = self.slider_state()
            assert value == f'f64:{expected}', f'same-sign keyboard step {index}: {value} != f64:{expected}'
            assert current == [counts[0]+index, counts[1]+index, counts[2]+index, counts[3]], current
        self.control('p1-slider-same-sign')
        self.record('native same-sign slider reaches the exact pointer endpoint and walks all five binary64 ticks in both directions with one event sequence per arrow')

    def date(self, theme_only=False):
        self.component('date')
        self.click_visible('下一次草稿时换肤')
        self.ensure('2026-12-03'); trigger_identity = self.find('2026-12-03', kind='Text')['hashcode']
        self.control('p1-motion-target-date')
        day_identity = self.date_button('2026-12-07')['hashcode']
        day_label_identity = self.date_label('2026-12-07')['hashcode']
        committed_label_identity = self.date_label('2026-12-03')['hashcode']
        self.dump('date-light-before-draft', screenshot=True); self.date_paint(False, trigger_identity, day_identity)
        self.choose_date('2026-12-07')
        self.date_paint(True, trigger_identity, day_identity)
        selected = self.date_label('2026-12-07'); old = self.date_label('2026-12-03')
        assert selected.get('hashcode') == day_label_identity and old.get('hashcode') == committed_label_identity, 'selection/theme rebuilt the actual calendar Text instead of updating its paint'
        assert selected.get('backgroundColor') != old.get('backgroundColor'), 'actual day endpoint paint did not follow the draft'
        self.dump('date-unsaved-draft-theme', screenshot=True)
        self.find('2026-12-03')  # The actual trigger retains the committed date under the open panel.
        self.calendar_action('取消日期')
        assert self.status('p1-date-state') == '已提交 2026-12-03 · 确认 0 · 取消 1'
        assert self.status('p1-date-draft') == '草稿预览 2026-12-07 · 事件 1', 'appearance refresh lost or emitted an extra draft'
        if theme_only:
            self.record('production date trigger/card/panel/text consume draft-triggered dark theme with native identities and one draft event retained')
            return
        self.control('p1-motion-target-date'); self.choose_date('2026-12-07'); self.calendar_action('确认日期')
        assert self.status('p1-date-state') == '已提交 2026-12-07 · 确认 1 · 取消 1'
        self.control('p1-accept'); self.control('p1-motion-target-date'); self.choose_date('2026-12-08'); self.calendar_action('确认日期')
        assert self.status('p1-date-state') == '已提交 2026-12-07 · 确认 2 · 取消 1'
        self.control('p1-accept')
        self.click_visible('确认后立即重开一次'); self.choose_date('2026-12-09'); self.calendar_action('确认日期')
        self.date_button('2026-12-09')
        self.keyboard_back()
        assert self.status('p1-date-state').startswith('已提交 2026-12-09 · 确认 3'), 'closed-reopen lost previous immutable result'
        self.dump('date-confirm-reopen', screenshot=True)
        self.click_visible('下一次草稿时收紧约束'); self.control('p1-motion-target-date'); self.choose_date('2026-12-11')
        assert self.calendar_button('确认日期').get('enabled') == 'false', 'constraint invalidation left actual Confirm enabled'
        assert self.date_button('2026-12-11').get('enabled') == 'false', 'new minimum20 left the invalidated actual day enabled'
        self.tap(self.date_button('2026-12-11')); self.dump('date-invalidated-day-attempt')
        assert self.calendar_button('确认日期').get('enabled') == 'false', 'invalidated day tap enabled confirmation'
        assert self.date_button('2026-12-20').get('enabled') == 'true'
        self.choose_date('2026-12-20')
        assert self.calendar_button('确认日期').get('enabled') == 'true' and self.date_fill('2026-12-20') != self.date_fill('2026-12-11'), 'allowed minimum20 cannot become the actual draft'
        self.tap(self.date_button('2026-12-11')); self.dump('date-invalidated-after-valid-day', screenshot=True)
        assert self.calendar_button('确认日期').get('enabled') == 'true' and self.date_fill('2026-12-20') != self.date_fill('2026-12-11'), 'disabled day changed the newer valid draft'
        self.calendar_action('取消日期')
        assert self.status('p1-date-state').startswith('已提交 2026-12-09 · 确认 3'), 'constraint update silently changed committed value'
        assert self.status('p1-date-draft') == '草稿预览 2026-12-20 · 事件 6', 'disabled day attempts emitted a draft or confirmation event'
        self.click_visible('运行中把最早日期改为二十日')
        self.record('date unsaved draft survives callback-triggered appearance, cancel/confirm, host refusal and closed-reopen')

    def date_range(self):
        self.component('range')
        initial = self.status('p1-range-state')
        self.control('p1-motion-target-range')
        self.choose_date('2026-12-06'); self.choose_date('2026-12-05')
        assert self.calendar_button('确认区间').get('enabled') == 'false', 'earlier second day silently swapped'
        self.dump('range-incomplete-disabled-footer', screenshot=True)
        self.choose_date('2026-12-12')
        assert self.calendar_button('确认区间').get('enabled') == 'false', 'range crossed disabled tenth day'
        self.choose_date('2026-12-13'); self.calendar_action('确认区间')
        assert self.status('p1-range-state').startswith('已提交 2026-12-12 / 2026-12-13 · 确认 1'), self.status('p1-range-state')
        self.control('p1-motion-target-range'); self.choose_date('2026-12-15'); self.keyboard_back()
        assert self.status('p1-range-state').startswith('已提交 2026-12-12 / 2026-12-13 · 确认 1'), 'Back committed a partial range'
        self.dump('range-draft-cancel', screenshot=True)
        self.record('date range restarts earlier/cross-disabled anchors and Back preserves committed interval')

    def popovers(self):
        self.component('popover'); self.control('p1-popover')
        self.find('可交互弹出内容')
        scope = self.find(node_id='p1-popup-input').get('hierarchy', '') + ','
        original_editor = next(node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('hierarchy', '').startswith(scope))
        assert original_editor.get('text') == '', 'common Popup form should begin empty with a placeholder'
        self.tap(original_editor); self.run('shell', 'uitest', 'uiInput', 'text', '面板内输入')
        time.sleep(.6); self.dump('popover-fixed-keyboard', screenshot=True)
        app = next(node for node in p0.nodes(self.last) if node.get('type') == 'root' and node.get('bundleName') == 'site.sxxw.themecatalog')
        keyboards = [node for node in p0.nodes(self.last) if node.get('type') == 'root' and 'inputmethod' in node.get('bundleName', '')]
        assert keyboards, 'A real native input method did not open'
        field = self.find('面板内输入', kind='TextInput'); done = self.button_for_text('完成选择')
        assert field.get('hashcode') == original_editor.get('hashcode') and field.get('focused') == 'true', 'keyboard/options update rebuilt the Popup editor or lost focus'
        fx1, fy1, fx2, fy2 = p0.bounds(field); bx1, by1, bx2, by2 = p0.bounds(done)
        scrolls = [node for node in p0.nodes(self.last) if node.get('type') == 'Scroll' and node.get('visible') == 'true'
                   and p0.bounds(node)[0] <= min(fx1, bx1) and p0.bounds(node)[1] <= min(fy1, by1)
                   and p0.bounds(node)[2] >= max(fx2, bx2) and p0.bounds(node)[3] >= max(fy2, by2)]
        assert scrolls, 'Popup did not retain a measured native Scroll with its input and action'
        surface = min(scrolls, key=lambda node: (p0.bounds(node)[2] - p0.bounds(node)[0]) * (p0.bounds(node)[3] - p0.bounds(node)[1]))
        left, top, right, bottom = p0.bounds(surface); app_left, app_top, app_right, app_bottom = p0.bounds(app)
        # Calibrate vp using a different, established P0 control in the native tree;
        # do not derive the expected inset from the Popup helper under test.
        margin = round(12 * self.vp_scale)
        assert left >= app_left + margin - 2 and right <= app_right - margin + 2, 'Popup crossed the 12vp horizontal safe inset'
        assert top >= app_top + margin - 2 and bottom <= app_bottom - margin + 2, 'Popup overlaps the keyboard or safe inset'
        original_field = p0.bounds({'bounds': field['origBounds']})
        assert p0.bounds(field) == original_field, 'native input is clipped inside the naturally measured Popup'
        assert fx1 >= left + margin - 2 and fx2 <= right - margin + 2, 'native input exceeds the padded Popup content bounds'
        self.record('native Popup input retains usable action above fixed keyboard and measured twelve-vp safe inset',
                    surfaceBounds=p0.bounds(surface), usableWindowBounds=p0.bounds(app), physicalMargin=margin,
                    fieldBounds=p0.bounds(field), originalFieldBounds=original_field)
        self.keyboard_back()
        self.click_visible('完成选择')
        assert not any(node.get('text') == '完成选择' and node.get('visible') == 'true' for node in p0.nodes(self.last))
        self.control('p1-popover'); self.keyboard_back()
        self.click_visible('程序打开面板'); self.keyboard_back()
        self.dump('popover-repeated', screenshot=True)
        self.record('interactive Popover closes after a local action, Back and repeated programmatic opening')
        self.component('tooltip'); self.control('p1-tooltip')
        self.find('这是通用文字提示，沿用Popup的同一锚定底层。')
        self.dump('tooltip-open', screenshot=True); self.keyboard_back()
        self.record('Tooltip is readable and available by touch without hover')

    def popover_unavailable(self):
        self.component('popover'); self.control('p1-disable')
        self.click_visible('程序打开面板')
        assert self.status('p1-result') == '面板由程序关闭', 'unavailable Popup left its programmatic open result pending'
        assert not any(node.get('text') == '完成选择' and node.get('visible') == 'true' for node in p0.nodes(self.last))
        self.control('p1-disable'); self.click_visible('程序打开面板')
        self.find('可交互弹出内容')
        self.keyboard_back()
        assert self.status('p1-result') == '面板已结束'
        self.record('disabled programmatic Popup open settles and enabled retry opens and closes')

    def progress_badges(self):
        self.component('progress'); self.click_visible('更新进度')
        assert self.status('p1-progress-state') == '宿主进度 50%'
        self.click_visible('切换不定模式'); self.control('p1-reduce')
        assert self.status('p1-progress-state') == '不定等待，不显示百分比'
        self.dump('progress-reduced-waiting', screenshot=True); self.control('p1-reduce')
        self.record('progress switches determinate/indeterminate without completion and reduced waiting stays visible')
        self.component('count'); self.ensure('99+')
        self.click_visible('设为0或超过上限')
        assert not any(node.get('text') == '99+' and node.get('visible') == 'true' for node in p0.nodes(self.last))
        self.ensure('宿主内容继续可操作'); self.click_visible('显示零'); self.ensure('0')
        self.dump('badge-zero-and-host', screenshot=True)
        self.record('count cap, hidden zero, explicit zero and host content retention are independent')

    def inputs_p1(self):
        self.component('input')
        self.ensure(node_id='p1-number-input')
        field = self.number_editor(near_header=True)
        assert field.get('text') == '1,234.50', 'common NumberInput initial display differs'
        identity = field['hashcode']; self.tap(field)
        self.run('shell', 'uitest', 'uiInput', 'text', '9')
        self.dump('numeric-native-edit')
        assert any(node.get('hashcode') == identity and node.get('text') == '1,234.509'
                   and node.get('focused') == 'true' for node in p0.nodes(self.last)), 'real native edit did not retain its focused NumberInput'
        self.click_visible(node_id='p1-theme')
        fields = [node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('hashcode') == identity]
        assert len(fields) == 1 and fields[0].get('focused') == 'true', 'format/theme replaced native text input or focus'
        assert self.font_color(fields[0]) == '#FFECECF3' and self.ancestor_fill(fields[0], '#FF141419'), 'numeric native text/fill did not actually consume dark theme'
        previous_display = fields[0]['text']
        self.control('p1-number-format')
        fields = [node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('hashcode') == identity]
        assert len(fields) == 1 and fields[0].get('focused') == 'true', 'separator change replaced native editor or focus'
        assert fields[0]['text'] == previous_display.translate(str.maketrans(',.', '.,'))
        self.keyboard_back()
        assert self.status('p1-number-state') == '规范串 1234.509 · 输入事件 1 · 局部动作 0', 'format/theme changed the canonical edit or emitted an extra input/action event'
        self.reveal_gallery_card(['p1-input-pair'], '240 + 8 + 96，不足宽度整块换行，两个编辑对象独立')
        pair_prefix = self.find(node_id='p1-input-pair').get('hierarchy', '') + ','
        fields = sorted([node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('hierarchy', '').startswith(pair_prefix)], key=lambda node: node['hierarchy'])
        assert len(fields) == 2 and all(node.get('text') == '' for node in fields), 'shared initial Pair must start empty'
        self.tap(fields[0]); self.run('shell', 'uitest', 'uiInput', 'text', '保留第一输入'); self.keyboard_back()
        self.reveal_gallery_card(['p1-input-pair'], '240 + 8 + 96，不足宽度整块换行，两个编辑对象独立')
        second = next(node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('hierarchy', '').startswith(pair_prefix) and node.get('text') == '')
        self.tap(second); self.run('shell', 'uitest', 'uiInput', 'text', '标记'); self.keyboard_back()
        first = self.find('保留第一输入', kind='TextInput'); second = self.find('标记', kind='TextInput')
        identities = [first['hashcode'], second['hashcode']]
        self.click_visible('窄宽度预览，输入框保留')
        for identity, expected in zip(identities, ['保留第一输入', '标记']):
            assert any(node.get('hashcode') == identity and node.get('text') == expected for node in p0.nodes(self.last)), 'Pair resize recreated a native input'
        self.dump('input-pair-narrow', screenshot=True)
        pair = self.find(node_id='p1-input-pair')
        flex = next(node for node in p0.nodes(self.last) if node.get('type') == 'Flex' and node.get('hierarchy') == pair['hierarchy'] + ',0')
        items = [node for node in p0.nodes(self.last) if node.get('type') == '__Common__' and node.get('hierarchy') in [flex['hierarchy'] + ',0', flex['hierarchy'] + ',1']]
        items.sort(key=lambda node: node['hierarchy'])
        assert len(items) == 2
        boxes = [p0.bounds({'bounds': node.get('origBounds') or node['bounds']}) for node in items]
        assert abs((boxes[0][2] - boxes[0][0]) / self.vp_scale - 240) <= 1 and abs((boxes[1][2] - boxes[1][0]) / self.vp_scale - 96) <= 1, 'narrow Pair stretched its preferred item widths'
        assert boxes[0][0] == boxes[1][0] and abs((boxes[1][1] - boxes[0][3]) / self.vp_scale - 8) <= 1, 'narrow Pair did not wrap whole items with its eight-vp gap'
        self.record('numeric native edit/theme focus and Pair narrow layout retain real TextInput instances')
        self.ensure('局部动作不改文本')
        def local_action():
            value = self.find('局部动作不改文本'); _, top, right, bottom = p0.bounds(value)
            buttons = [node for node in p0.nodes(self.last) if node.get('type') == 'Button' and node.get('visible') == 'true'
                       and p0.bounds(node)[0] >= right and abs((p0.bounds(node)[1] + p0.bounds(node)[3] - top - bottom) / 2) <= 20 * self.vp_scale]
            assert len(buttons) == 1, 'Expected the actual local action next to the unchanged native field'
            return buttons[0]
        self.tap(local_action()); self.dump('input-local-action')
        assert self.status('p1-result') == '局部操作已报告，文本未自动改变'
        self.click_visible('只读组合'); self.ensure('局部动作不改文本')
        assert local_action().get('enabled') == 'false', 'read-only local action still enabled'
        self.click_visible('只读组合'); self.control('p1-disable'); self.ensure('局部动作不改文本')
        assert local_action().get('enabled') == 'false', 'disabled local action still enabled'
        self.control('p1-disable')
        self.record('local action reports feedback without changing text and native action disables for read-only/disabled input')

    def number_editor(self, near_header=False):
        for _ in range(5):
            layout = self.reveal_gallery_card(['p1-number-input'], '规范串与展示分离，组合输入原样保留')
            prefix = self.find(node_id='p1-number-input').get('hierarchy', '') + ','
            fields = [node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('hierarchy', '').startswith(prefix) and node.get('visible') == 'true']
            assert len(fields) == 1, 'Expected exactly one real editable NumberInput'
            left, top, right, bottom = layout['viewportPx']
            upper_bottom = top + (bottom - top) * .5
            if not near_header or p0.bounds(fields[0])[3] <= upper_bottom:
                return fields[0]
            # A lower caret makes API26 pan the whole page and hide its header.
            # Scroll the actual field into the upper half before focusing it,
            # preserving the original keyboard-open theme/focus assertions.
            travel = min(max(p0.bounds(fields[0])[3] - upper_bottom, 24 * self.vp_scale), (bottom - top) * .2)
            center, x = (top + bottom) / 2, left + 10 * self.vp_scale
            self.gallery_swipe(round(x), round(center + travel / 2), round(x), round(center - travel / 2))
        raise AssertionError('Cannot position actual NumberInput above the keyboard while retaining its full preview card')

    def number_action_button(self):
        # An icon-only button's accessibilityText is not exported as Text by
        # this API26 uitest dump. Resolve its unique real Button from the
        # production NumberInput hierarchy, never an invisible label or point.
        prefix = self.find(node_id='p1-number-input').get('hierarchy', '') + ','
        nodes = p0.nodes(self.last)
        dividers = [node for node in nodes if node.get('type') == 'Rect' and node.get('visible') == 'true'
                    and node.get('hierarchy', '').startswith(prefix)
                    and abs((p0.bounds(node)[2] - p0.bounds(node)[0]) / self.vp_scale - 1) <= .5
                    and abs((p0.bounds(node)[3] - p0.bounds(node)[1]) / self.vp_scale - 12) <= .5]
        assert len(dividers) == 1, 'NumberInput action must retain its actual one-by-twelve-vp divider'
        row = ','.join(dividers[0]['hierarchy'].split(',')[:-1])
        assert any(node.get('type') == 'Row' and node.get('hierarchy') == row for node in nodes)
        buttons = [node for node in nodes if node.get('type') == 'Button' and node.get('visible') == 'true'
                   and node.get('hierarchy', '').startswith(row + ',')]
        assert len(buttons) == 1, 'Divider row must contain exactly one actual native ellipsis action'
        icon = [node for node in nodes if node.get('type') == 'Path' and node.get('hierarchy', '').startswith(buttons[0]['hierarchy'] + ',')]
        assert len(icon) == 1 and abs((p0.bounds(icon[0])[2] - p0.bounds(icon[0])[0]) / self.vp_scale - 16) <= .5, 'Number action must be the actual sixteen-vp ellipsis, not the fourteen-vp Clear button'
        return buttons[0]

    def number_clear_button(self):
        prefix = self.find(node_id='p1-number-input').get('hierarchy', '') + ','
        nodes = p0.nodes(self.last)
        icons = [node for node in nodes if node.get('type') == 'Path' and node.get('visible') == 'true'
                 and node.get('hierarchy', '').startswith(prefix)
                 and abs((p0.bounds(node)[2] - p0.bounds(node)[0]) / self.vp_scale - 14) <= .5
                 and abs((p0.bounds(node)[3] - p0.bounds(node)[1]) / self.vp_scale - 14) <= .5]
        assert len(icons) == 1, 'Focused NumberInput must contain its unique actual fourteen-vp Clear icon'
        buttons = [node for node in nodes if node.get('type') == 'Button' and node.get('visible') == 'true'
                   and icons[0]['hierarchy'].startswith(node.get('hierarchy', '') + ',')]
        assert len(buttons) == 1 and buttons[0].get('enabled') == 'true', 'Clear icon must belong to one enabled native button'
        return buttons[0]

    def input_backspace(self):
        self.component('input')
        self.ensure(node_id='p1-number-input')
        field = self.number_editor(near_header=True)
        self.tap(field); self.dump('numeric-backspace-setup-focus')
        self.tap(self.number_clear_button()); self.dump('numeric-backspace-actual-clear')
        self.run('shell', 'uitest', 'uiInput', 'text', '12345.60')
        self.dump('numeric-backspace-setup-native-edit')
        self.keyboard_back()
        assert self.status('p1-number-state').startswith('规范串 12345.60 ·'), 'real input setup did not establish the historical regression value'
        # A directory round trip resets example counters but deliberately retains the host value.
        # Take the identity baseline only now, so the two Backspaces share one actual TextInput.
        self.component('input')
        baseline = self.status('p1-number-state')
        action_count = int(re.search(r'局部动作 (\d+)', baseline)[1])
        assert baseline == f'规范串 12345.60 · 输入事件 0 · 局部动作 {action_count}'
        # Reading page feedback can scroll the editor out of the native dump.
        # Resolve its real current geometry after that read, not a stale point.
        field = self.number_editor(near_header=True); identity = field['hashcode']
        assert field.get('text') == '12,345.60'
        self.tap(field); self.dump('numeric-backspace-focused-editor')
        assert any(node.get('hashcode') == identity and node.get('text') == '12,345.60'
                   and node.get('focused') == 'true' for node in p0.nodes(self.last)), 'Backspace sequence has no actual focused NumberInput'
        self.run('shell', 'uitest', 'uiInput', 'keyEvent', '2081')  # Home
        for _ in range(3):
            self.run('shell', 'uitest', 'uiInput', 'keyEvent', '2015')  # Right
        self.run('shell', 'uitest', 'uiInput', 'keyEvent', '2055')  # Backspace
        self.dump('numeric-backspace-over-group')
        assert self.find('12,345.60', kind='TextInput')['hashcode'] == identity, 'removing a grouping separator changed or replaced the editor'
        self.run('shell', 'uitest', 'uiInput', 'keyEvent', '2055')
        self.dump('numeric-backspace-digit', screenshot=True)
        current = self.find('1,345.60', kind='TextInput')
        assert current['hashcode'] == identity and current['focused'] == 'true'
        self.keyboard_back()
        assert self.status('p1-number-state') == f'规范串 1345.60 · 输入事件 1 · 局部动作 {action_count}', 'the second Backspace must regroup the remaining digits with one value event'
        self.record('group separator Backspace crosses the delimiter and then deletes and regroups the digit in the same native editor')

    def input_selection(self):
        self.component('input')
        field = self.number_editor(near_header=True)
        identity = field['hashcode']
        self.tap(field)

        def focused_text(value):
            field = self.find(value, kind='TextInput')
            assert field['hashcode'] == identity and field.get('focused') == 'true', field

        def key(*codes):
            self.run('shell', 'uitest', 'uiInput', 'keyEvent', *codes)

        self.dump('number-selection-focused')
        focused_text('1,234.50')
        key('2081'); key('2015')  # Home, then before the comma.
        self.control('p1-number-format')
        focused_text('1.234,50')
        assert self.find(node_id='p1-number-state')['text'] == '规范串 1234.50 · 输入事件 0 · 局部动作 0'
        key('2055')
        self.dump('number-before-group-deletes-digit', screenshot=True)
        focused_text('234,50')

        key('2081')
        self.run('shell', 'uitest', 'uiInput', 'text', '1')
        self.dump('number-restored-for-trailing-caret')
        focused_text('1.234,50')
        key('2081'); key('2015'); key('2015')  # After the period.
        self.control('p1-number-format')
        focused_text('1,234.50')
        assert self.find(node_id='p1-number-state')['text'] == '规范串 1234.50 · 输入事件 2 · 局部动作 0'
        key('2055')
        self.dump('number-after-group-crosses-delimiter', screenshot=True)
        focused_text('1,234.50')
        key('2055')
        self.dump('number-after-group-then-deletes-digit')
        focused_text('234.50')

        key('2081')
        self.run('shell', 'uitest', 'uiInput', 'text', '1')
        self.dump('number-restored-for-group-selection')
        focused_text('1,234.50')
        key('2081'); key('2015'); key('2047', '2015')  # Select only the comma with Shift+Right.
        self.control('p1-number-format')
        focused_text('1.234,50')
        assert self.find(node_id='p1-number-state')['text'] == '规范串 1234.50 · 输入事件 4 · 局部动作 0'
        key('2071')  # Forward Delete collapses the separator-only selection without editing the value.
        self.dump('number-selection-deletes-only-delimiter', screenshot=True)
        focused_text('1.234,50')
        assert self.find(node_id='p1-number-state')['text'] == '规范串 1234.50 · 输入事件 4 · 局部动作 0'
        key('2071')
        self.dump('number-selection-next-forward-delete-reaches-digit')
        focused_text('134,50')

        self.keyboard_back()
        assert self.status('p1-number-state') == '规范串 134.50 · 输入事件 5 · 局部动作 0'
        self.record('native separator switches preserve both caret sides and a separator-only selection, same editor and focus, with one callback per actual edit')

    def inline_date(self):
        self.component('date'); self.click_visible('程序更新日期')
        self.reveal_inline_calendar()
        original_fill = self.date_fill('2026-12-06', True)
        self.choose_date('2026-12-07', True)
        assert self.status('p1-date-state') == '已提交 2026-12-06 · 确认 0 · 取消 0', 'inline draft silently committed'
        self.calendar_action('确认日期', True)
        assert self.status('p1-date-state') == '已提交 2026-12-07 · 确认 1 · 取消 0'
        self.reveal_inline_calendar(); self.choose_date('2026-12-08', True)
        self.calendar_action('取消草稿', True)
        assert self.status('p1-date-state') == '已提交 2026-12-07 · 确认 1 · 取消 1'
        self.reveal_inline_calendar()
        assert self.date_fill('2026-12-07', True) == original_fill, 'cancel did not restore committed inline highlight'
        self.control('p1-accept'); self.reveal_inline_calendar(); self.choose_date('2026-12-09', True)
        self.calendar_action('确认日期', True)
        assert self.status('p1-date-state') == '已提交 2026-12-07 · 确认 2 · 取消 1'
        self.reveal_inline_calendar()
        assert self.date_fill('2026-12-07', True) == original_fill, 'same-value host refusal did not restore inline highlight'
        assert self.date_fill('2026-12-09', True) != original_fill, 'rejected inline draft retained selected paint'
        assert self.date_button('2026-12-10', True).get('enabled') == 'false'
        self.dump('inline-date-refused-highlight', screenshot=True); self.control('p1-accept')
        self.record('actual inline date shares draft-only selection, confirm/cancel and rejected host highlight restoration')

    def inline_range(self):
        self.component('range'); self.click_visible('程序更新区间'); self.reveal_inline_calendar()
        original_fill = self.date_fill('2026-12-06', True)
        self.choose_date('2026-12-07', True)
        assert self.calendar_button('确认区间', True).get('enabled') == 'false', 'incomplete inline range can confirm'
        self.choose_date('2026-12-09', True); self.calendar_action('确认区间', True)
        assert self.status('p1-range-state') == '已提交 2026-12-07 / 2026-12-09 · 确认 1 · 取消 0'
        self.reveal_inline_calendar(); self.choose_date('2026-12-11', True); self.choose_date('2026-12-12', True)
        self.calendar_action('取消草稿', True)
        assert self.status('p1-range-state') == '已提交 2026-12-07 / 2026-12-09 · 确认 1 · 取消 1'
        self.control('p1-accept'); self.reveal_inline_calendar()
        self.choose_date('2026-12-12', True); self.choose_date('2026-12-13', True); self.calendar_action('确认区间', True)
        assert self.status('p1-range-state') == '已提交 2026-12-07 / 2026-12-09 · 确认 2 · 取消 1'
        self.reveal_inline_calendar()
        assert self.date_fill('2026-12-07', True) == original_fill and self.date_fill('2026-12-09', True) == original_fill, 'rejected inline range did not restore both committed endpoints'
        assert self.date_fill('2026-12-12', True) != original_fill
        self.dump('inline-range-refused-endpoints', screenshot=True); self.control('p1-accept')
        self.record('actual inline range rejects incomplete confirmation and restores canceled/rejected committed endpoints')

    def input_action(self):
        self.component('input'); self.ensure(node_id='p1-number-input')
        before = self.status('p1-number-state'); events = int(re.search(r'输入事件 (\d+)', before)[1]); actions = int(re.search(r'局部动作 (\d+)', before)[1])
        field = self.number_editor(near_header=True); identity = field['hashcode']
        self.tap(field); self.dump('number-action-focus')
        assert any(node.get('hashcode') == identity and node.get('focused') == 'true' for node in p0.nodes(self.last)), 'Number editor did not establish actual focus before the action'
        self.reveal_gallery_card(['p1-number-input'], '规范串与展示分离，组合输入原样保留'); self.tap(self.number_action_button()); self.dump('number-action-filled', screenshot=True)
        field = self.find('9,876,543.2100', kind='TextInput')
        assert field['hashcode'] == identity and field.get('focused') == 'true', 'trailing action replaced the editor or lost focus'
        self.keyboard_back()
        assert self.status('p1-number-state') == f'规范串 9876543.2100 · 输入事件 {events} · 局部动作 {actions + 1}', 'program action emitted a user input event or failed canonical trailing zeros'
        self.click_visible('只读组合'); read_only = self.status('p1-number-state')
        self.reveal_gallery_card(['p1-number-input'], '规范串与展示分离，组合输入原样保留')
        assert self.number_action_button().get('enabled') == 'false', 'read-only number action remains enabled'
        self.tap(self.number_action_button()); self.dump('number-action-readonly')
        assert self.status('p1-number-state') == read_only
        self.click_visible('只读组合'); self.control('p1-disable'); disabled = self.status('p1-number-state')
        self.reveal_gallery_card(['p1-number-input'], '规范串与展示分离，组合输入原样保留')
        assert self.number_action_button().get('enabled') == 'false', 'disabled number action remains enabled'
        self.tap(self.number_action_button()); self.dump('number-action-disabled')
        assert self.status('p1-number-state') == disabled
        self.control('p1-disable')
        self.record('number ellipsis action retains actual focused editor and canonical zeros without input events, disabled/read-only remain gated')

    def waiting_motion(self):
        self.component('progress')
        for mode, control in [('waiting', 'p1-waiting-play'), ('waiting-reduce', 'p1-waiting-reduce')]:
            self.run('shell', 'rm', '-f', '/data/app/el2/100/base/site.sxxw.themecatalog/haps/catalog/cache/elements-p1-motion-trace.json')
            trigger = self.ensure(node_id=control)
            prefix = trigger.get('hierarchy', '') + ','
            buttons = [node for node in p0.nodes(self.last) if node.get('hierarchy', '').startswith(prefix) and node.get('type') == 'Button' and node.get('visible') == 'true']
            self.tap(buttons[0] if buttons else trigger)
            time.sleep(2.1)
            self.dump(mode + '-motion', screenshot=True)
            target = self.directory / (mode + '-frames.json')
            self.run('file', 'recv', '/data/app/el2/100/base/site.sxxw.themecatalog/haps/catalog/cache/elements-p1-motion-trace.json', str(target))
            trace = json.loads(target.read_text()); frames = trace['frames']
            assert trace['category'] == 'progress' and trace['action'] == mode and len(frames) >= 5 and frames[-1]['elapsedMs'] >= 1700
            circular = [(frame['elapsedMs'], node) for frame in frames for node in frame['nodes'] if node['path'].startswith('circular') and node['type'] == 'Path' and (node.get('paint') or {}).get('commands')]
            assert circular, 'line target cannot stand in for the actual circular Paths'
            arcs = [(elapsed, node) for elapsed, node in circular if (node.get('paint') or {})['commands'].count('C') == 3]
            tracks = [(elapsed, node) for elapsed, node in circular if (node.get('paint') or {})['commands'].count('C') == 4]
            assert arcs and tracks, 'waiting circle must retain a full track and separate 75-percent arc'
            commands = {node['paint']['commands'] for _, node in arcs}
            assert len(commands) >= 3, 'circle has no actual intermediate arc drawing'
            angles = []
            for elapsed, node in arcs:
                points = [float(value) for value in re.findall(r'[-+]?(?:\d*\.)?\d+(?:[eE][-+]?\d+)?', node['paint']['commands'])]
                assert abs(node['widthPx'] / self.vp_scale - 24) <= 1 and abs(node['heightPx'] / self.vp_scale - 24) <= 1
                center = 12 * self.vp_scale; radius = math.hypot(points[0] - center, points[1] - center)
                assert abs(radius / self.vp_scale - 10) <= .2, 'circle path escaped the shared radius10 geometry'
                angles.append((elapsed, math.atan2(points[1] - center, points[0] - center)))
            line = [(frame['elapsedMs'], node) for frame in frames for node in frame['nodes'] if node['path'].startswith('target') and node['type'] == 'Rect']
            assert line, 'waiting trace lacks its original line target'
            groups = {}
            for elapsed, node in line: groups.setdefault(node['id'], []).append((elapsed, node))
            moving = max(groups.values(), key=lambda values: len({(round(n['x'], 3), round(n['widthPx'], 3)) for _, n in values}))
            track_width = max(node['widthPx'] for _, node in line)
            assert max(node['widthPx'] for _, node in moving) <= track_width * .3 + 2, 'indeterminate line segment is wider than 30 percent'
            if mode == 'waiting':
                unwrapped = [angles[0][1]]
                for (_, previous), (_, current) in zip(angles, angles[1:]): unwrapped.append(unwrapped[-1] + (current - previous + math.pi) % (2 * math.pi) - math.pi)
                elapsed = angles[-1][0] - angles[0][0]; travelled = unwrapped[-1] - unwrapped[0]
                assert elapsed >= 1200 and travelled > 2 * math.pi, 'circle did not present more than one full rotation'
                observed_period = elapsed * 2 * math.pi / travelled
                assert 800 <= observed_period <= 1200, f'actual circular period differs from 1000ms: {observed_period}'
                # FrameNode transformed positions are vp; measured widths and
                # Path commands are px. Keep the same physical 75-percent gate.
                assert (max(n['x'] for _, n in moving) - min(n['x'] for _, n in moving)) * self.vp_scale >= track_width * .75, 'line did not travel through and leave the clipped viewport'
                assert min(n['widthPx'] for _, n in moving) <= track_width * .15 and max(n['widthPx'] for _, n in moving) >= track_width * .25, 'line lacks actual entering/leaving clipped widths'
                self.record('actual independent circle radius10/24/75-percent track and 1000ms rotation, original line enters/leaves with clipped 30-percent segment', frames=len(frames), observedCircularPeriodMs=observed_period)
            else:
                action = trace.get('presentedActionElapsedMs'); assert isinstance(action, (int, float))
                after = [frame for frame in frames if frame['elapsedMs'] > action]
                assert len(after) >= 2 and after[1]['elapsedMs'] <= action + 80
                related = lambda node: node['type'] in ['Path', 'Rect'] and (node['path'].startswith('target') or node['path'].startswith('circular'))
                final = [node for node in frames[-1]['nodes'] if related(node)]; assert final
                expected = json.dumps(final, sort_keys=True)
                assert all(json.dumps([node for node in frame['nodes'] if related(node)], sort_keys=True) == expected for frame in frames if frame['elapsedMs'] >= after[1]['elapsedMs']), 'line or circle continued drawing after reduction'
                last_arcs = [node for node in frames[-1]['nodes'] if node['path'].startswith('circular') and node['type'] == 'Path' and (node.get('paint') or {}).get('commands', '').count('C') == 3]
                assert last_arcs and len({node['paint']['commands'] for node in last_arcs}) == 1
                start = [float(value) for value in re.findall(r'[-+]?(?:\d*\.)?\d+(?:[eE][-+]?\d+)?', last_arcs[0]['paint']['commands'])][:2]
                assert abs(start[0] / self.vp_scale - 12) <= .2 and abs(start[1] / self.vp_scale - 2) <= .2, 'reduced circle does not start at minus ninety degrees'
                last_line = [node for node in frames[-1]['nodes'] if node['path'].startswith('target') and node['type'] == 'Rect']
                segment = min(last_line, key=lambda node: node['widthPx']); track = max(last_line, key=lambda node: node['widthPx'])
                assert abs(segment['widthPx'] - track['widthPx'] * .3) <= 2 and abs(segment['x'] - track['x']) * self.vp_scale <= 2, 'reduced line is not left-aligned static 30-percent segment'
                self.record('actual independent circle and original line reach stable reduced drawing by the second post-action frame', frames=len(frames))
                self.control('p1-reduce')

    def feedback(self):
        self.component('radio'); self.click_visible('选项二')
        assert self.status('p1-result').startswith('选择 选项二'), 'actual Radio action did not report feedback'
        self.dump('radio-action-feedback', screenshot=True)
        self.component('mixed')
        assert self.status('p1-result') == '尚未操作', 'new page retained another component feedback'
        self.dump('new-component-feedback-reset', screenshot=True)
        self.component('radio')
        assert self.status('p1-radio-state').startswith('当前 second'), 'resetting feedback changed the controlled value'
        assert self.status('p1-result') == '尚未操作'
        self.record('component navigation resets unrelated feedback while retaining controlled Radio value')

    def motion(self):
        for category in self.args.motion_categories.split(','):
            self.component(category)
            for mode in self.args.motion_modes.split(','):
                self.run('shell', 'rm', '-f', '/data/app/el2/100/base/site.sxxw.themecatalog/haps/catalog/cache/elements-p1-motion-trace.json')
                control_id = {'normal': 'p1-motion-play', 'reverse': 'p1-motion-reverse', 'reduce': 'p1-motion-reduce'}[mode]
                trigger = self.ensure(node_id=control_id)
                if trigger.get('clickable') != 'true':
                    prefix = trigger.get('hierarchy', '') + ','
                    buttons = [node for node in p0.nodes(self.last) if node.get('hierarchy', '').startswith(prefix) and node.get('type') == 'Button' and node.get('visible') == 'true']
                    if buttons: trigger = buttons[0]
                # Do not run dumpLayout during the 1.8s frame trace: its Inspector work can stall the UI thread.
                self.tap(trigger)
                time.sleep(2.1)
                self.dump(f'{category}-{mode}-motion', screenshot=True)
                target = self.directory / f'{category}-{mode}-frames.json'
                self.run('file', 'recv', '/data/app/el2/100/base/site.sxxw.themecatalog/haps/catalog/cache/elements-p1-motion-trace.json', str(target))
                trace = json.loads(target.read_text())
                assert trace['category'] == category and trace['action'] == mode
                frames = trace['frames']; assert len(frames) >= 5 and frames[-1]['elapsedMs'] >= 1700
                panel_motion = category in ['date', 'range']
                related = lambda node: (node['type'] == 'Scroll' and node['path'] == 'popup') if panel_motion else (node['path'].startswith('target') and node['type'] in ['Path', 'Rect'])
                samples = {}
                for frame in frames:
                    for node in frame['nodes']:
                        if not related(node): continue
                        signature = json.dumps({k: node.get(k) for k in ['x', 'y', 'widthPx', 'heightPx', 'opacity', 'paint']}, sort_keys=True)
                        samples.setdefault((node['id'], node['type']), set()).add(signature)
                moving = max([len(values) for values in samples.values()] or [0])
                assert moving >= 3, f'{category}/{mode} did not show actual intermediate native drawing'
                if panel_motion:
                    ids = {node['id'] for frame in frames for node in frame['nodes'] if related(node)}
                    assert len(ids) == 1, f'{category}/{mode} did not identify one actual animated panel Scroll'
                    mid_opacities = {round(node['opacity'], 6) for frame in frames for node in frame['nodes'] if related(node) and 0 < node['opacity'] < 1}
                    assert len(mid_opacities) >= 3, f'{category}/{mode} lacks three actual intermediate panel opacities'
                    mid_positions = {(round(node['x'], 5), round(node['y'], 5)) for frame in frames for node in frame['nodes'] if related(node) and 0 < node['opacity'] < 1}
                    assert len(mid_positions) >= 3, f'{category}/{mode} lacks actual intermediate panel transforms'
                    if mode == 'reverse':
                        action_time = trace.get('presentedActionElapsedMs')
                        assert isinstance(action_time, (int, float))
                        after = [node for frame in frames if frame['elapsedMs'] > action_time for node in frame['nodes'] if related(node)]
                        assert sum(first['opacity'] > second['opacity'] + 1e-6 for first, second in zip(after, after[1:])) >= 2, f'{category} did not actually reverse its panel opacity'
                        assert not [node for node in frames[-1]['nodes'] if related(node)], f'{category} reverse did not dismiss the actual panel'
                elif category == 'mixed' and mode == 'normal':
                    paths = {json.dumps((node.get('paint') or {}).get('commands'), sort_keys=True) for frame in frames for node in frame['nodes'] if related(node) and node['type'] == 'Path'}
                    paths.discard('null')
                    assert len(paths) >= 3, 'mixed checkbox did not show actual trimmed mark drawing'
                elif category == 'slider':
                    thumb_positions = {round(node['x'], 5) for frame in frames for node in frame['nodes'] if related(node) and abs(node['widthPx'] - 14 * self.vp_scale) < 2 and abs(node['heightPx'] - 14 * self.vp_scale) < 2}
                    assert len(thumb_positions) >= 3, f'Slider/{mode} did not present intermediate thumb positions'
                if mode == 'reduce':
                    action_time = trace.get('presentedActionElapsedMs')
                    assert isinstance(action_time, (int, float)), f'{category} never executed reduction after real presented motion'
                    final_nodes = [node for node in frames[-1]['nodes'] if related(node)]
                    assert final_nodes, f'{category} has no visible final reduced drawing'
                    expected = json.dumps(final_nodes, sort_keys=True)
                    after_action = [frame for frame in frames if frame['elapsedMs'] > action_time]
                    assert len(after_action) >= 2 and after_action[1]['elapsedMs'] <= action_time + 80, f'{category} has no two actual post-reduction frames within 80ms'
                    checkpoint = after_action[1]['elapsedMs']
                    reduced_frames = [frame for frame in frames if frame['elapsedMs'] >= checkpoint]
                    assert all(json.dumps([node for node in frame['nodes'] if related(node)], sort_keys=True) == expected for frame in reduced_frames), f'{category} did not snap by the second actual frame after reduction'
                    tail_nodes = [[node for node in frame['nodes'] if related(node)] for frame in frames if frame['elapsedMs'] >= 700]
                    assert tail_nodes and all(tail_nodes), f'{category} disappeared after motion reduction'
                    tail = [json.dumps(nodes, sort_keys=True) for nodes in tail_nodes]
                    assert tail and len(set(tail)) == 1, f'{category} continued motion after reduction'
                self.record(f'actual P1 render frames {category}/{mode}', frames=len(frames), maximumDistinctPresentedSamples=moving)
                if category in ['date', 'range'] and mode != 'reverse': self.keyboard_back()
                if mode == 'reduce': self.control('p1-reduce')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--hdc', type=Path, required=True); parser.add_argument('--target', required=True)
    parser.add_argument('--hap', type=Path, required=True); parser.add_argument('--artifacts', type=Path, required=True)
    parser.add_argument('--gallery-categories', default=','.join(COMPONENTS), help='Explicit gallery subset; every requested primary/extra card still requires the full visibility checks')
    parser.add_argument('--motion-categories', default='mixed,slider,progress,date,range', help='Explicit motion subset; default retains all five categories and all original frame assertions')
    parser.add_argument('--motion-modes', default='normal,reverse,reduce', help='Explicit native motion modes; default retains all fifteen sequences')
    parser.add_argument('--checks', default='gallery,selection,slider,date,range,popovers,progress-badges,input,motion')
    args = parser.parse_args()
    assert set(args.motion_categories.split(',')) <= {'mixed', 'slider', 'progress', 'date', 'range'} and len(set(args.motion_categories.split(','))) == len(args.motion_categories.split(',')), 'Invalid or duplicate motion category'
    assert set(args.motion_modes.split(',')) <= {'normal', 'reverse', 'reduce'} and len(set(args.motion_modes.split(','))) == len(args.motion_modes.split(',')), 'Invalid or duplicate motion mode'
    args.artifacts.mkdir(parents=True, exist_ok=False)
    runner = NativeP1(args)
    try:
        runner.write('input.json', {'target': args.target, 'policy': 'automation', 'artifactDir': str(args.artifacts),
                                    'redactionPolicy': 'local-synthetic-catalog-only-no-input-text-in-frame-trace', 'bundleScope': 'site.sxxw.themecatalog',
                                    'hap': str(args.hap), 'hapSHA256': hashlib.sha256(args.hap.read_bytes()).hexdigest(),
                                    'testSourceSHA256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
                                    'requestedChecks': args.checks.split(','), 'galleryCategories': args.gallery_categories.split(','),
                                    'motionCategories': args.motion_categories.split(','), 'motionModes': args.motion_modes.split(',')})
        version = runner.run('shell', 'param', 'get', 'const.ohos.apiversion').strip()
        runner.run('install', str(args.hap)); runner.run('shell', 'aa', 'force-stop', 'site.sxxw.themecatalog')
        runner.run('shell', 'aa', 'start', '-b', 'site.sxxw.themecatalog', '-a', 'ThemeCatalogAbility', '--ps', 'example', 'elements-p1')
        for attempt in range(8):
            runner.dump(f'p1-launch-{attempt + 1}')
            if any(node.get('id') == 'p1-theme' and node.get('visible') == 'true' for node in p0.nodes(runner.last)):
                break
            time.sleep(.25)
        else:
            raise AssertionError('P1 catalog did not reach its native directory after launch')
        runner.dump('p1-directory', screenshot=True)
        _, _, right, _ = p0.bounds(runner.find(node_id='p1-theme'))
        left = p0.bounds(runner.find(node_id='p1-theme'))[0]
        runner.vp_scale = (right - left) / 48
        runner.write('density.json', {'pixelsPerVp': runner.vp_scale, 'basis': 'measured 48vp P0 IconButton in the actual native tree'})
        mapping = {'mixed-disabled': runner.mixed_disabled, 'calendar-disabled': runner.calendar_disabled, 'final-preview': runner.final_preview, 'selection': runner.selection, 'slider': runner.slider, 'slider-endpoint': runner.slider_endpoint, 'slider-wide-discrete': runner.slider_wide_discrete,
                   'slider-same-sign': runner.slider_same_sign,
                   'date': runner.date, 'date-theme': lambda: runner.date(True), 'range': runner.date_range, 'popovers': runner.popovers,
                   'popover-unavailable': runner.popover_unavailable, 'progress-badges': runner.progress_badges,
                   'input': runner.inputs_p1, 'input-backspace': runner.input_backspace, 'input-selection': runner.input_selection, 'feedback': runner.feedback,
                   'inline-date': runner.inline_date, 'inline-range': runner.inline_range, 'input-action': runner.input_action,
                   'waiting-motion': runner.waiting_motion, 'motion': runner.motion, 'gallery': runner.gallery}
        for check in args.checks.split(','):
            assert check in mapping, check; mapping[check]()
        runner.write('summary.json', {'status': 'passed', 'target': args.target, 'apiVersion': version, 'checks': runner.results})
        print(json.dumps({'status': 'passed', 'records': len(runner.results), 'artifacts': str(args.artifacts)}), flush=True)
    except Exception as error:
        runner.write('summary.json', {'status': 'failed', 'target': args.target, 'error': str(error), 'checks': runner.results})
        try: runner.dump('failure', screenshot=True)
        except Exception: pass
        raise


if __name__ == '__main__':
    main()

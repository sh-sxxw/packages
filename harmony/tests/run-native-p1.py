#!/usr/bin/env python3
"""Bounded HDC checks of the real P1 catalog HAP and actual native render frames."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import subprocess
import time

spec = importlib.util.spec_from_file_location('p0_native', Path(__file__).with_name('run-native-elements.py'))
p0 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(p0)

COMPONENTS = ['radio', 'mixed', 'slider', 'date', 'range', 'popover', 'tooltip', 'progress', 'count', 'input']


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
        raw = [node for node in p0.nodes(self.last)
               if (text is None or node.get('text') == text or node.get('originalText') == text)
               and (node_id is None or node.get('id') == node_id)]
        scrolls = [node for node in p0.nodes(self.last) if node.get('type') == 'Scroll' and node.get('visible') == 'true']
        preferred = 'down'
        if raw and scrolls:
            viewport = max(scrolls, key=lambda node: p0.bounds(node)[3] - p0.bounds(node)[1])
            original = p0.bounds({'bounds': raw[0].get('origBounds') or raw[0]['bounds']})
            if original[1] < p0.bounds(viewport)[1]: preferred = 'up'
        for direction in ['current', preferred, 'down' if preferred == 'up' else 'up']:
            for attempt in range(1 if direction == 'current' else 5):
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
                if direction == 'up':
                    self.swipe(right - 40, top + 200, right - 40, bottom - 100)
                else:
                    self.swipe(right - 40, bottom - 100, right - 40, top + 150)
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
        trigger = self.find('2026-12-03', kind='Text'); month = self.find('2026-12', kind='Text')
        foreground = '#FFECECF3' if dark else '#FF16181E'
        panel = '#FF0A0A0E' if dark else '#FFFFFFFF'
        assert trigger['hashcode'] == trigger_identity and self.date_button('2026-12-07')['hashcode'] == day_identity, 'theme refresh recreated trigger/day nodes'
        assert trigger.get('backgroundColor', '').upper() == ('#FF141419' if dark else '#FFF5F6F9'), 'actual trigger fill stayed in the previous appearance'
        assert self.font_color(trigger) == foreground and self.font_color(month) == foreground, 'actual trigger/panel text paint stayed in the previous appearance'
        assert self.ancestor_fill(month, panel), 'actual calendar panel fill stayed in the previous appearance'
        assert self.ancestor_fill(trigger, panel), 'actual preview card fill stayed in the previous appearance'

    def date_button(self, key):
        matches = [node for node in p0.nodes(self.last) if node.get('id', '').endswith('-' + key) and node.get('visible') == 'true']
        assert len(matches) == 1, f'Expected one native date cell {key}, got {len(matches)}'
        return matches[0]

    def choose_date(self, key):
        self.tap(self.date_button(key))
        self.dump('date-draft')

    def gallery(self):
        for category in COMPONENTS:
            self.component(category)
            self.dump(category + '-light', screenshot=True)
            self.click_visible(node_id='p1-theme')
            self.dump(category + '-dark', screenshot=True)
            self.click_visible(node_id='p1-theme')
        self.record('ten actual P1 catalog pages render Chinese in both appearances')

    def selection(self):
        self.component('radio')
        self.click_visible('第二项')
        assert self.status('p1-radio-state') == '当前 second · 选择 1 · 重选 0'
        assert self.find('second', kind='Radio').get('checked') == 'true'
        self.click_visible('第二项')
        assert self.status('p1-radio-state') == '当前 second · 选择 1 · 重选 1'
        self.control('p1-accept')
        self.click_visible('第一项')
        assert self.status('p1-radio-state') == '当前 second · 选择 2 · 重选 1'
        assert self.find('second', kind='Radio').get('checked') == 'true' and self.find('first', kind='Radio').get('checked') == 'false'
        self.control('p1-disable')
        self.click_visible('第一项')
        assert self.status('p1-radio-state') == '当前 second · 选择 2 · 重选 1'
        self.control('p1-disable'); self.control('p1-accept')
        self.click_visible('程序切换')
        self.click_visible('重排选项')
        assert self.status('p1-radio-state') == '当前 first · 选择 2 · 重选 1'
        self.record('radio change/reselect, rejected host value, disabled and silent program/reorder')
        self.component('mixed')
        for index, state in enumerate(['checked', 'mixed', 'unchecked'], 1):
            self.control('p1-motion-target-mixed')
            assert self.status('p1-mixed-state') == f'状态 {state} · 操作 {index}'
        self.control('p1-accept'); self.control('p1-motion-target-mixed')
        assert self.status('p1-mixed-state') == '状态 unchecked · 操作 4'
        self.control('p1-disable'); self.control('p1-motion-target-mixed')
        assert self.status('p1-mixed-state') == '状态 unchecked · 操作 4'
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
        self.click_visible('程序切换端点')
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

    def date(self, theme_only=False):
        self.component('date')
        self.click_visible('下一次草稿时换肤')
        self.ensure('2026-12-03'); trigger_identity = self.find('2026-12-03', kind='Text')['hashcode']
        self.control('p1-motion-target-date')
        day_identity = self.date_button('2026-12-07')['hashcode']
        self.dump('date-light-before-draft', screenshot=True); self.date_paint(False, trigger_identity, day_identity)
        self.choose_date('2026-12-07')
        self.date_paint(True, trigger_identity, day_identity)
        self.ensure('2026-12-07')
        selected = self.date_button('2026-12-07'); old = self.date_button('2026-12-03')
        assert selected.get('backgroundColor') != old.get('backgroundColor'), 'actual day endpoint paint did not follow the draft'
        self.dump('date-unsaved-draft-theme', screenshot=True)
        self.find('2026-12-03')  # The actual trigger retains the committed date under the open panel.
        self.click_visible('取消')
        assert self.status('p1-date-state') == '已提交 2026-12-03 · 确认 0 · 取消 1'
        assert self.status('p1-date-draft') == '草稿预览 2026-12-07 · 事件 1', 'appearance refresh lost or emitted an extra draft'
        if theme_only:
            self.record('production date trigger/card/panel/text consume draft-triggered dark theme with native identities and one draft event retained')
            return
        self.control('p1-motion-target-date'); self.choose_date('2026-12-07'); self.click_visible('确认日期')
        assert self.status('p1-date-state') == '已提交 2026-12-07 · 确认 1 · 取消 1'
        self.control('p1-accept'); self.control('p1-motion-target-date'); self.choose_date('2026-12-08'); self.click_visible('确认日期')
        assert self.status('p1-date-state') == '已提交 2026-12-07 · 确认 2 · 取消 1'
        self.control('p1-accept')
        self.click_visible('确认后立即重开一次'); self.choose_date('2026-12-09'); self.click_visible('确认日期')
        self.date_button('2026-12-09')
        self.keyboard_back()
        assert self.status('p1-date-state').startswith('已提交 2026-12-09 · 确认 3'), 'closed-reopen lost previous immutable result'
        self.dump('date-confirm-reopen', screenshot=True)
        self.click_visible('下一次草稿时收紧约束'); self.control('p1-motion-target-date'); self.choose_date('2026-12-11')
        assert self.find('确认日期', kind='Button').get('enabled') == 'false', 'constraint invalidation left actual Confirm enabled'
        self.ensure('2026-12-11'); self.click_visible('取消')
        assert self.status('p1-date-state').startswith('已提交 2026-12-09 · 确认 3'), 'constraint update silently changed committed value'
        self.click_visible('运行中把最早日期改为二十日')
        self.record('date unsaved draft survives callback-triggered appearance, cancel/confirm, host refusal and closed-reopen')

    def date_range(self):
        self.component('range')
        initial = self.status('p1-range-state')
        self.control('p1-motion-target-range')
        self.choose_date('2026-12-06'); self.choose_date('2026-12-05')
        assert self.find('确认区间', kind='Button').get('enabled') == 'false', 'earlier second day silently swapped'
        self.choose_date('2026-12-12')
        assert self.find('确认区间', kind='Button').get('enabled') == 'false', 'range crossed disabled tenth day'
        self.choose_date('2026-12-13'); self.click_visible('确认区间')
        assert self.status('p1-range-state').startswith('已提交 2026-12-12 / 2026-12-13 · 确认 1'), self.status('p1-range-state')
        self.control('p1-motion-target-range'); self.choose_date('2026-12-15'); self.keyboard_back()
        assert self.status('p1-range-state').startswith('已提交 2026-12-12 / 2026-12-13 · 确认 1'), 'Back committed a partial range'
        self.dump('range-draft-cancel', screenshot=True)
        self.record('date range restarts earlier/cross-disabled anchors and Back preserves committed interval')

    def popovers(self):
        self.component('popover'); self.control('p1-popover')
        self.find('锚定当前位置，内容和局部动作由宿主组合。')
        original_editor = self.find('面板内输入', kind='TextInput')
        self.tap(original_editor)
        time.sleep(.6); self.dump('popover-fixed-keyboard', screenshot=True)
        app = next(node for node in p0.nodes(self.last) if node.get('type') == 'root' and node.get('bundleName') == 'site.sxxw.themecatalog')
        keyboards = [node for node in p0.nodes(self.last) if node.get('type') == 'root' and 'inputmethod' in node.get('bundleName', '')]
        assert keyboards, 'A real native input method did not open'
        field = self.find('面板内输入', kind='TextInput'); done = self.button_for_text('完成局部操作')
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
        self.click_visible('完成局部操作')
        assert not any(node.get('text') == '完成局部操作' and node.get('visible') == 'true' for node in p0.nodes(self.last))
        self.control('p1-popover'); self.keyboard_back()
        self.click_visible('程序打开面板'); self.keyboard_back()
        self.dump('popover-repeated', screenshot=True)
        self.record('interactive Popover closes after a local action, Back and repeated programmatic opening')
        self.component('tooltip'); self.control('p1-tooltip')
        self.find('提示支持点击与键盘，不依赖悬停。')
        self.dump('tooltip-open', screenshot=True); self.keyboard_back()
        self.record('Tooltip is readable and available by touch without hover')

    def popover_unavailable(self):
        self.component('popover'); self.control('p1-disable')
        self.click_visible('程序打开面板')
        assert self.status('p1-result') == '面板由程序关闭', 'unavailable Popup left its programmatic open result pending'
        assert not any(node.get('text') == '完成局部操作' and node.get('visible') == 'true' for node in p0.nodes(self.last))
        self.control('p1-disable'); self.click_visible('程序打开面板')
        self.find('锚定当前位置，内容和局部动作由宿主组合。')
        self.keyboard_back()
        assert self.status('p1-result') == '面板已结束'
        self.record('disabled programmatic Popup open settles and enabled retry opens and closes')

    def progress_badges(self):
        self.component('progress'); self.click_visible('切换确定进度')
        assert self.status('p1-progress-state') == '宿主进度 80%'
        self.click_visible('切换不定进度'); self.control('p1-reduce')
        assert self.status('p1-progress-state') == '不定等待，不显示百分比'
        self.dump('progress-reduced-waiting', screenshot=True); self.control('p1-reduce')
        self.record('progress switches determinate/indeterminate without completion and reduced waiting stays visible')
        self.component('count'); self.ensure('99+')
        self.click_visible('数量归零')
        assert not any(node.get('text') == '99+' and node.get('visible') == 'true' for node in p0.nodes(self.last))
        self.ensure('宿主内容始终保留'); self.click_visible('显式显示零'); self.ensure('0')
        self.dump('badge-zero-and-host', screenshot=True)
        self.record('count cap, hidden zero, explicit zero and host content retention are independent')

    def inputs_p1(self):
        self.component('input')
        self.ensure(node_id='p1-number-input')
        field = next(node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('text') == '12,345.60')
        identity = field['hashcode']; self.tap(field)
        self.run('shell', 'uitest', 'uiInput', 'text', '9')
        self.dump('numeric-native-edit')
        assert '9' in self.status('p1-number-state')
        self.click_visible(node_id='p1-theme')
        fields = [node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('hashcode') == identity]
        assert len(fields) == 1 and fields[0].get('focused') == 'true', 'format/theme replaced native text input or focus'
        assert self.font_color(fields[0]) == '#FFECECF3' and self.ancestor_fill(fields[0], '#FF141419'), 'numeric native text/fill did not actually consume dark theme'
        canonical_status = self.status('p1-number-state')
        previous_display = fields[0]['text']
        self.control('p1-number-format')
        fields = [node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('hashcode') == identity]
        assert len(fields) == 1 and fields[0].get('focused') == 'true', 'separator change replaced native editor or focus'
        assert fields[0]['text'] == previous_display.translate(str.maketrans(',.', '.,'))
        assert self.status('p1-number-state') == canonical_status, 'format change emitted a user value event'
        self.keyboard_back()
        first = next(node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('text') == '保留第一输入')
        second = next(node for node in p0.nodes(self.last) if node.get('type') == 'TextInput' and node.get('text') == '标记')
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

    def input_backspace(self):
        self.component('input')
        self.ensure(node_id='p1-number-input')
        field = self.find('12,345.60', kind='TextInput')
        identity = field['hashcode']
        self.tap(field)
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
        assert self.status('p1-number-state') == '规范串 1345.60 · 输入事件 1', 'the second Backspace must delete the digit with one value event'
        self.record('group separator Backspace crosses the delimiter and then deletes the digit in the same native editor')

    def feedback(self):
        self.component('radio'); self.click_visible('第二项')
        assert self.status('p1-result').startswith('选择 第二项'), 'actual Radio action did not report feedback'
        self.dump('radio-action-feedback', screenshot=True)
        self.component('mixed')
        assert self.status('p1-result') == '尚未操作', 'new page retained another component feedback'
        self.dump('new-component-feedback-reset', screenshot=True)
        self.component('radio')
        assert self.status('p1-radio-state').startswith('当前 second'), 'resetting feedback changed the controlled value'
        assert self.status('p1-result') == '尚未操作'
        self.record('component navigation resets unrelated feedback while retaining controlled Radio value')

    def motion(self):
        for category in ['mixed', 'slider', 'progress', 'date', 'range']:
            self.component(category)
            for mode in ['normal', 'reverse', 'reduce']:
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
    parser.add_argument('--checks', default='selection,slider,date,range,popovers,progress-badges,input,motion,gallery')
    args = parser.parse_args(); args.artifacts.mkdir(parents=True, exist_ok=False)
    runner = NativeP1(args)
    try:
        runner.write('input.json', {'target': args.target, 'policy': 'automation', 'artifactDir': str(args.artifacts),
                                    'redactionPolicy': 'local-synthetic-catalog-only-no-input-text-in-frame-trace', 'bundleScope': 'site.sxxw.themecatalog',
                                    'hap': str(args.hap), 'hapSHA256': hashlib.sha256(args.hap.read_bytes()).hexdigest(),
                                    'testSourceSHA256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest()})
        version = runner.run('shell', 'param', 'get', 'const.ohos.apiversion').strip()
        runner.run('install', str(args.hap)); runner.run('shell', 'aa', 'force-stop', 'site.sxxw.themecatalog')
        runner.run('shell', 'aa', 'start', '-b', 'site.sxxw.themecatalog', '-a', 'ThemeCatalogAbility', '--ps', 'example', 'elements-p1')
        runner.dump('p1-directory', screenshot=True)
        _, _, right, _ = p0.bounds(runner.find(node_id='p1-theme'))
        left = p0.bounds(runner.find(node_id='p1-theme'))[0]
        runner.vp_scale = (right - left) / 48
        runner.write('density.json', {'pixelsPerVp': runner.vp_scale, 'basis': 'measured 48vp P0 IconButton in the actual native tree'})
        mapping = {'selection': runner.selection, 'slider': runner.slider, 'slider-endpoint': runner.slider_endpoint,
                   'date': runner.date, 'date-theme': lambda: runner.date(True), 'range': runner.date_range, 'popovers': runner.popovers,
                   'popover-unavailable': runner.popover_unavailable, 'progress-badges': runner.progress_badges,
                   'input': runner.inputs_p1, 'input-backspace': runner.input_backspace, 'feedback': runner.feedback,
                   'motion': runner.motion, 'gallery': runner.gallery}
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

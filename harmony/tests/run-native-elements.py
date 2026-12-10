#!/usr/bin/env python3
"""Bounded HDC tests against the actual catalog HAP; no fabricated UI or framework input injection."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import time

COMPONENTS = [
    ('button', 'Button 按钮'), ('icon', 'IconButton 图标按钮'), ('input', 'Input 输入'),
    ('search', 'SearchInput 搜索'), ('secure', 'SecureInput 安全文本'),
    ('checkbox', 'Checkbox 复选框'), ('switch', 'Switch 开关'),
    ('segmented', 'Segmented 分段选择'), ('card', 'Card 卡片'), ('badge', 'Badge 状态标签'),
    ('divider', 'Divider 分隔线'), ('state', 'Empty / StateView 状态'), ('skeleton', 'Skeleton 骨架'),
    ('progress', 'Progress 加载'), ('dialog', 'Dialog 对话框'), ('sheet', 'Sheet / ChoiceSheet 面板'),
    ('menu', 'Menu 菜单'), ('appbar', 'AppBar 顶部栏'), ('tabbar', 'TabBar 标签栏'),
    ('layers', 'Overlay / Layers 层级')
]


def nodes(tree):
    result = []
    def visit(node):
        if isinstance(node, dict):
            if 'attributes' in node:
                result.append(node['attributes'])
            for child in node.values():
                visit(child)
        elif isinstance(node, list):
            for child in node:
                visit(child)
    visit(tree)
    return result


def bounds(node):
    return [int(part) for part in re.findall(r'-?\d+', node['bounds'])]


class NativeCatalog:
    def __init__(self, args):
        self.args = args
        self.directory = args.artifacts
        self.ledger = []
        self.sequence = 0
        self.last = None
        self.results = []

    def run(self, *args):
        command = [str(self.args.hdc), '-t', self.args.target, *args]
        started = time.monotonic()
        result = subprocess.run(command, capture_output=True, text=True, timeout=25)
        self.ledger.append({'command': command, 'exitCode': result.returncode,
                            'elapsedSeconds': round(time.monotonic() - started, 3),
                            'stdout': result.stdout, 'stderr': result.stderr})
        self.write('commands.json', self.ledger)
        if result.returncode:
            raise RuntimeError(f'{command}: {result.stdout} {result.stderr}')
        return result.stdout

    def write(self, name, value):
        (self.directory / name).write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n')

    def dump(self, name='state', screenshot=False):
        self.sequence += 1
        name = f'{self.sequence:03d}-{name}'
        remote = '/data/local/tmp/sxxw-elements-native-test'
        self.run('shell', 'uitest', 'dumpLayout', '-p', remote + '.json', '-a')
        self.run('file', 'recv', remote + '.json', str(self.directory / (name + '.json')))
        self.last = json.loads((self.directory / (name + '.json')).read_text())
        if screenshot:
            self.run('shell', 'uitest', 'screenCap', '-p', remote + '.png')
            self.run('file', 'recv', remote + '.png', str(self.directory / (name + '.png')))
        return self.last

    def find(self, text=None, node_id=None, kind=None, tree=None):
        matches = [node for node in nodes(tree or self.last)
                   if (text is None or node.get('text') == text)
                   and (node_id is None or node.get('id') == node_id)
                   and (kind is None or node.get('type') == kind)]
        matches = [node for node in matches if node.get('visible') == 'true' and bounds(node)[3] > bounds(node)[1]]
        if not matches:
            raise AssertionError(f'No visible node: text={text}, id={node_id}, type={kind}')
        return matches[0]

    def tap(self, node):
        left, top, right, bottom = bounds(node)
        self.run('shell', 'uitest', 'uiInput', 'click', str((left + right) // 2), str((top + bottom) // 2))
        time.sleep(0.2)

    def click(self, text=None, node_id=None, kind=None):
        self.tap(self.find(text, node_id, kind))
        self.dump('after-click')

    def button_for_text(self, text):
        # Custom-content ArkUI Buttons expose their visible label as a child Text
        # in uitest, rather than copying that text into the Button's attributes.
        label = self.find(text)
        x1, y1, x2, y2 = bounds(label)
        candidates = [node for node in nodes(self.last) if node.get('type') == 'Button'
                      and bounds(node)[0] <= x1 and bounds(node)[1] <= y1
                      and bounds(node)[2] >= x2 and bounds(node)[3] >= y2]
        assert candidates, f'No native Button contains the label {text}'
        return min(candidates, key=lambda node: (bounds(node)[2] - bounds(node)[0]) * (bounds(node)[3] - bounds(node)[1]))

    def swipe(self, left, top, right, bottom):
        self.run('shell', 'uitest', 'uiInput', 'swipe', str(left), str(top), str(right), str(bottom))
        time.sleep(0.2)
        self.dump('after-swipe')

    def component(self, component_id):
        label = dict(COMPONENTS)[component_id]
        self.click(node_id='elements-catalog-menu')
        for attempt in range(7):
            try:
                item = self.find(label, kind='MenuItem')
                if bounds(item)[3] - bounds(item)[1] >= 80:
                    self.tap(item)
                    self.dump(component_id)
                    self.find(label)
                    return
            except AssertionError:
                pass
            menus = [node for node in nodes(self.last) if node.get('type') == 'Menu']
            if not menus:
                raise AssertionError('Native catalog menu did not open')
            left, top, right, bottom = bounds(menus[0])
            self.swipe((left + right) // 2, bottom - 100, (left + right) // 2, top + 200)
        raise AssertionError(f'Cannot scroll to menu option {label}')

    def ensure(self, text=None, node_id=None):
        for attempt in range(6):
            try:
                return self.find(text, node_id)
            except AssertionError:
                scroll = self.find(kind='Scroll')
                left, top, right, bottom = bounds(scroll)
                self.swipe(right - 80, bottom - 120, right - 80, top + 250)
        raise AssertionError(f'Cannot scroll to {text or node_id}')

    def inputs(self):
        return [node for node in nodes(self.last) if node.get('type') == 'TextInput' and node.get('visible') == 'true']

    def input_snapshot(self):
        field = self.inputs()[0]
        return {'text': field['text'], 'node': field['hashcode'], 'focused': field['focused']}

    def field_accessory(self, field):
        left, top, right, bottom = bounds(field)
        buttons = [node for node in nodes(self.last) if node.get('type') == 'Button' and node.get('enabled') == 'true'
                   and bounds(node)[0] >= right and bounds(node)[1] < bottom and bounds(node)[3] > top]
        if len(buttons) != 1:
            raise AssertionError(f'Expected one text-field accessory, got {len(buttons)}')
        return buttons[0]

    def keyboard_back(self):
        self.run('shell', 'uitest', 'uiInput', 'keyEvent', 'Back')
        time.sleep(0.2)
        self.dump('after-back')

    def record(self, name, **details):
        self.results.append({'check': name, 'status': 'passed', **details})
        self.write('results.json', self.results)
        print(json.dumps(self.results[-1], ensure_ascii=False), flush=True)

    def check_button(self):
        self.component('button')
        self.click('主要按钮')
        for label in ['禁用不触发', '加载不触发']:
            self.tap(self.ensure(label))
            self.dump('button-disabled-loading')
        count = self.ensure(node_id='elements-action-count')
        assert count['text'] == '已操作 1 次', count
        self.dump('button-states', screenshot=True)
        self.record('button disabled/loading do not fire; normal action fires once', count=1)

    def check_input(self):
        self.component('input')
        self.tap(self.inputs()[0])
        self.run('shell', 'uitest', 'uiInput', 'text', '中文控件123')
        self.dump('input-entered', screenshot=True)
        initial = self.input_snapshot()
        assert initial['text'] == '中文控件123' and initial['focused'] == 'true'
        # Shift+Left selects text without moving the editor when the keyboard
        # leaves the programmatic selection button outside the viewport.
        for _ in range(3):
            self.run('shell', 'uitest', 'uiInput', 'keyEvent', '2047', '2014')
        self.dump('input-selection')
        assert self.find(node_id='elements-input-selection')['text'] == '已选中 3 个字符'
        modes = []
        for mode in ['dark', 'light']:
            self.click(node_id='elements-theme-toggle')
            self.dump('input-' + mode, screenshot=True)
            current = self.input_snapshot()
            assert current == initial, (initial, current)
            assert self.find(node_id='elements-input-selection')['text'] == '已选中 3 个字符'
            modes.append(current)
        self.tap(self.field_accessory(self.inputs()[0]))
        self.dump('input-cleared')
        cleared = self.input_snapshot()
        assert cleared['text'] == '' and cleared['node'] == initial['node'] and cleared['focused'] == 'true', cleared
        self.keyboard_back()
        self.click('填入示例文字')
        assert self.input_snapshot()['text'] == '宿主更新文本'
        assert self.find(node_id='elements-input-status')['text'] == '用户编辑 2 次'
        self.record('native input, theme updates, clear once and silent host sync', before=initial, themes=modes)

    def check_secure(self):
        self.component('secure')
        self.tap(self.inputs()[0])
        self.dump('secure-focused')
        self.click('选择部分安全文本')
        assert self.find(node_id='elements-secure-selection')['text'] == '已选中 3 个字符'
        original = self.input_snapshot()
        self.tap(self.field_accessory(self.inputs()[0]))
        self.dump('secure-visible', screenshot=True)
        visible = self.input_snapshot()
        assert self.find(node_id='elements-secure-selection')['text'] == '已选中 3 个字符'
        assert visible['text'] == '安全文本123' and visible['node'] == original['node'] and visible['focused'] == 'true', visible
        self.tap(self.field_accessory(self.inputs()[0]))
        self.dump('secure-hidden')
        hidden = self.input_snapshot()
        assert self.find(node_id='elements-secure-selection')['text'] == '已选中 3 个字符'
        assert hidden['text'] != visible['text'] and hidden['node'] == original['node'] and hidden['focused'] == 'true', hidden
        self.keyboard_back()
        assert not any(node.get('text') == '只读安全样例' or node.get('originalText') == '只读安全样例' for node in nodes(self.last))
        self.record('secure visibility preserves partial selection, native input identity and focus',
                    selectionSetByHost=[1, 4], selectedCharactersBeforeAfter=[3, 3, 3],
                    before=original, visible=visible, hidden=hidden)

    def check_checkbox(self):
        self.component('checkbox')
        boxes = [node for node in nodes(self.last) if node.get('type') == 'Checkbox']
        assert len(boxes) >= 2, boxes
        self.tap(boxes[0])
        self.dump('checkbox-user', screenshot=True)
        assert self.find(node_id='elements-checkbox-status')['text'] == '当前已勾选'
        disabled = next(node for node in nodes(self.last) if node.get('type') == 'Checkbox' and node.get('enabled') == 'false')
        self.tap(disabled)
        self.dump('checkbox-disabled')
        assert self.find(node_id='elements-checkbox-status')['text'] == '当前已勾选'
        self.record('checkbox label/control value and disabled isolation')

    def check_segmented(self):
        self.component('segmented')
        self.click('第二项')
        self.click('第二项')
        status = self.ensure(node_id='elements-segment-status')['text']
        assert '第二项' in status and '重选 1 次' in status, status
        self.click('重排选项')
        assert '第二项' in self.find(node_id='elements-segment-status')['text']
        self.click('设置失配值')
        assert '未匹配' in self.find(node_id='elements-segment-status')['text']
        self.component('segmented')
        assert not any(node.get('description') == '已选中' for node in nodes(self.last))
        self.click('禁用项')
        assert not any(node.get('description') == '已选中' for node in nodes(self.last))
        self.dump('segmented-missing', screenshot=True)
        self.ensure('恢复第一项')
        self.click('恢复第一项')
        assert '第一项' in self.find(node_id='elements-segment-status')['text']
        self.click('切换选项标签')
        self.component('segmented')
        self.button_for_text('一号')
        self.button_for_text('二号')
        assert not any(node.get('text') in ('第一项', '第二项') for node in nodes(self.last))
        self.tap(self.ensure('切换第二项禁用'))
        self.dump('segmented-host-disables-option')
        self.component('segmented')
        second = self.button_for_text('二号')
        assert second['enabled'] == 'false', second
        self.tap(second)
        self.dump('segmented-disabled-replacement')
        self.ensure(node_id='elements-segment-status')
        assert '一号' in self.find(node_id='elements-segment-status')['text']
        self.component('segmented')
        self.ensure('切换选项标签')
        self.click('切换选项标签')
        self.ensure('切换第二项禁用')
        self.click('切换第二项禁用')
        self.component('segmented')
        assert self.button_for_text('第二项')['enabled'] == 'true'
        self.dump('segmented-selected-styles', screenshot=True)
        self.record('segmented select/reselect, disabled, reorder, missing value and same-ID label/disabled updates')

    def check_switch(self):
        self.component('switch')
        toggles = [node for node in nodes(self.last) if node.get('type') == 'Toggle']
        first_ids = {node['hashcode'] for node in toggles[:2]}
        baseline = int(re.search(r'\d+', self.find(node_id='elements-selection-status')['text']).group())
        self.tap(toggles[0])
        self.dump('switch-user')
        assert all(node['checked'] == 'true' for node in [n for n in nodes(self.last) if n.get('type') == 'Toggle'][:2])
        assert self.find(node_id='elements-selection-status')['text'] == f'用户变更 {baseline + 1} 次'
        self.click('反转外部值')
        assert self.find(node_id='elements-selection-status')['text'] == f'用户变更 {baseline + 1} 次'
        assert all(node['checked'] == 'false' for node in [n for n in nodes(self.last) if n.get('type') == 'Toggle'][:2])
        self.ensure('状态对照')
        target = next(node for node in nodes(self.last) if node.get('type') == 'Toggle'
                      and node['hashcode'] not in first_ids and node.get('enabled') == 'true' and node['checked'] == 'false')
        self.tap(target)
        self.dump('switch-unaccepted-value', screenshot=True)
        current = next(node for node in nodes(self.last) if node.get('hashcode') == target['hashcode'])
        assert current['checked'] == 'false', current
        self.record('switch host value, silent programmatic sync and rejected request snapback')

    def check_dialog(self):
        self.component('dialog')
        self.click('打开对话框')
        self.find('通用确认')
        self.dump('dialog-open', screenshot=True)
        self.click('确认')
        assert self.find(node_id='elements-result')['text'] == '已确认'
        self.click('打开对话框')
        self.keyboard_back()
        assert self.find(node_id='elements-result')['text'] == '已取消，未提交选择'
        toggles = [node for node in nodes(self.last) if node.get('type') == 'Toggle']
        self.tap(toggles[0])
        self.dump('dialog-host-refuses')
        self.click('打开对话框')
        self.keyboard_back()
        self.find('通用确认')
        self.click('确认')
        assert self.find(node_id='elements-result')['text'] == '已确认'
        self.record('native modal confirm, Back cancel and host-owned close request')

    def check_choice_and_menu(self):
        self.component('sheet')
        self.click('打开选择面板')
        self.click('禁用项')
        self.find('选择一个选项')
        self.click('第二项')
        assert self.find(node_id='elements-result')['text'] == '已选择：第二项'
        self.click('打开选择面板')
        self.keyboard_back()
        assert self.find(node_id='elements-result')['text'] == '已取消，未提交选择'
        self.component('menu')
        before = self.find(node_id='elements-result')['text']
        for label in ['空菜单不可打开', '全部禁用不可打开']:
            self.click(label)
            assert not any(node.get('type') == 'MenuItem' for node in nodes(self.last))
        self.click('打开操作菜单')
        self.keyboard_back()
        assert self.find(node_id='elements-result')['text'] == before
        self.record('choice/menu disabled and cancel paths do not submit selection')

    def check_display_navigation(self):
        self.component('skeleton')
        field = self.find(node_id='elements-skeleton-input')
        self.tap(field)
        self.run('shell', 'uitest', 'uiInput', 'text', '骨架保留123')
        self.dump('skeleton-edited')
        original = self.find(node_id='elements-skeleton-input')
        assert original['text'] == field['text'] + '骨架保留123', original
        self.keyboard_back()
        toggles = [node for node in nodes(self.last) if node.get('type') == 'Toggle']
        self.tap(toggles[1])  # Explicit reduceMotion also exercises the static group path.
        self.dump('skeleton-reduce-motion')
        self.tap(next(node for node in nodes(self.last) if node.get('hashcode') == toggles[0]['hashcode']))
        self.dump('skeleton-loading', screenshot=True)
        self.tap(original)
        self.dump('skeleton-loading-input-blocked')
        assert not any(node.get('type') == 'TextInput' and node.get('focused') == 'true' for node in nodes(self.last))
        self.tap(next(node for node in nodes(self.last) if node.get('hashcode') == toggles[0]['hashcode']))
        self.dump('skeleton-restored')
        restored = self.find(node_id='elements-skeleton-input')
        assert restored['hashcode'] == original['hashcode'] and restored['text'] == original['text'], (original, restored)

        self.component('appbar')
        title = self.find('示例标题')
        left, top, right, bottom = bounds(title)
        bar_buttons = [node for node in nodes(self.last) if node.get('type') == 'Button'
                       and bounds(node)[1] < bottom and bounds(node)[3] > top]
        leading = next(node for node in bar_buttons if bounds(node)[2] <= left)
        action = next(node for node in bar_buttons if bounds(node)[0] >= right)
        self.tap(leading)
        self.dump('appbar-leading')
        assert self.find(node_id='elements-result')['text'] == '已请求返回，由宿主决定导航'
        self.tap(action)
        self.dump('appbar-action')
        assert self.find(node_id='elements-result')['text'] == '已请求搜索'

        self.component('tabbar')
        baseline = int(re.search(r'重选 (\d+)', self.find(node_id='elements-tab-status')['text']).group(1))
        self.tap(self.button_for_text('第二项'))
        self.dump('tabbar-select')
        self.tap(self.button_for_text('第二项'))
        self.dump('tabbar-reselect')
        assert self.find(node_id='elements-tab-status')['text'] == f'当前标签：第二项，重选 {baseline + 1} 次'
        self.tap(self.button_for_text('禁用项'))
        self.dump('tabbar-disabled')
        assert self.find(node_id='elements-tab-status')['text'] == f'当前标签：第二项，重选 {baseline + 1} 次'
        self.tap(self.find(kind='Toggle'))
        self.dump('tabbar-equal-width')
        assert self.find(node_id='elements-tab-status')['text'] == f'当前标签：第二项，重选 {baseline + 1} 次'

        self.component('layers')
        self.click('显示局部蒙层')
        self.tap(self.find('点击蒙层由宿主决定关闭。'))
        self.dump('overlay-backdrop')
        assert self.find(node_id='elements-result')['text'] == '已收到背景点击'

        self.component('state')
        self.ensure('重试')
        self.click('重试')
        assert self.ensure(node_id='elements-result')['text'] == '已请求重试'
        self.record('skeleton retains native content and blocks focus while loading; local bars/layers/state actions',
                    skeletonNodeBeforeAfter=[original['hashcode'], restored['hashcode']],
                    skeletonText=restored['text'])

    def gallery(self):
        for key, _label in COMPONENTS:
            self.component(key)
            self.dump('preview-' + key, screenshot=True)
        self.record('all twenty P0 component previews render in the native catalog', count=len(COMPONENTS))

    def check_progress(self):
        self.component('progress')
        if self.find(kind='Toggle')['checked'] == 'true':
            self.tap(self.find(kind='Toggle'))
            self.dump('progress-normalize-motion')
        self.find(kind='LoadingProgress')
        self.dump('progress-normal', screenshot=True)
        self.tap(self.find(kind='Toggle'))
        self.dump('progress-static', screenshot=True)
        static = self.find(kind='Circle')
        assert not any(node.get('type') == 'LoadingProgress' for node in nodes(self.last))
        self.click(node_id='elements-theme-toggle')
        self.dump('progress-static-dark', screenshot=True)
        assert self.find(kind='Circle')['hashcode'] == static['hashcode']
        self.component('state')
        self.ensure('正在加载')
        self.find(kind='Circle')
        assert not any(node.get('type') == 'LoadingProgress' for node in nodes(self.last))
        self.dump('state-static-loading', screenshot=True)
        self.component('progress')
        self.tap(self.find(kind='Toggle'))
        self.dump('progress-normal-restored')
        self.find(kind='LoadingProgress')
        assert not any(node.get('type') == 'Circle' for node in nodes(self.last))
        self.click(node_id='elements-theme-toggle')
        self.record('reduced-motion Progress remains visible as a static native Circle, also in loading StateView',
                    staticNodeAcrossTheme=static['hashcode'], normalRestored=True)

    def main(self):
        listing = subprocess.run([str(self.args.hdc), 'list', 'targets', '-v'], capture_output=True, text=True, timeout=10)
        assert listing.returncode == 0 and any(self.args.target in line and 'Connected' in line for line in listing.stdout.splitlines())
        if self.args.hap:
            self.run('install', str(self.args.hap.resolve()))
        self.run('shell', 'aa', 'force-stop', 'site.sxxw.themecatalog')
        self.run('shell', 'aa', 'start', '-b', 'site.sxxw.themecatalog', '-a', 'ThemeCatalogAbility')
        time.sleep(0.5)
        self.dump('index')
        self.click(node_id='open-elements')
        self.api_version = self.run('shell', 'param', 'get', 'const.ohos.apiversion').strip()
        checks = {'button': self.check_button, 'input': self.check_input, 'secure': self.check_secure, 'checkbox': self.check_checkbox, 'switch': self.check_switch, 'segmented': self.check_segmented, 'dialog': self.check_dialog, 'choice-menu': self.check_choice_and_menu, 'display-nav': self.check_display_navigation, 'progress': self.check_progress, 'gallery': self.gallery}
        for name in self.args.checks:
            checks[name]()
        self.write('summary.json', {'status': 'passed', 'target': self.args.target,
                                   'apiVersion': self.api_version,
                                   'scope': 'real HDC/uitest; no Hypium or untested-platform claim',
                                   'checks': self.results})
        print(json.dumps({'status': 'passed', 'checks': len(self.results), 'artifacts': str(self.directory)}, ensure_ascii=False))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--hdc', type=Path, required=True)
    parser.add_argument('--target', required=True, help='An explicit Connected target, never the first device implicitly')
    parser.add_argument('--hap', type=Path, help='Optional catalog HAP to install on this target')
    parser.add_argument('--checks', nargs='+', choices=['button', 'input', 'secure', 'checkbox', 'switch', 'segmented', 'dialog', 'choice-menu', 'display-nav', 'progress', 'gallery'], default=['button', 'input', 'secure', 'checkbox', 'switch', 'segmented', 'dialog', 'choice-menu', 'display-nav', 'progress', 'gallery'])
    parser.add_argument('--artifacts', type=Path, required=True, help='New or empty local output directory')
    args = parser.parse_args()
    if not args.hdc.is_file() or (args.hap and not args.hap.is_file()):
        parser.error('HDC/HAP must point to existing files')
    if args.artifacts.exists() and any(args.artifacts.iterdir()):
        parser.error('Use a new/empty artifacts directory so stale evidence cannot pass')
    args.artifacts.mkdir(parents=True, exist_ok=True)
    catalog = NativeCatalog(args)
    catalog.write('run-config.json', {'target': args.target, 'policy': 'automation',
                                     'redactionPolicy': 'local-demo-only-no-user-data',
                                     'artifactDir': str(args.artifacts), 'perCommandTimeoutSeconds': 25, 'checks': args.checks,
                                     'testScriptSHA256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
                                     'hapSHA256': hashlib.sha256(args.hap.read_bytes()).hexdigest() if args.hap else None})
    try:
        catalog.main()
    except Exception as error:
        catalog.write('summary.json', {'status': 'failed', 'reason': str(error), 'checks': catalog.results})
        raise


if __name__ == '__main__':
    main()

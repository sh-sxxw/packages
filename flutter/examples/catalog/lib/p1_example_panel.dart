import 'package:flutter/material.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

class P1ExamplePanel extends StatefulWidget {
  const P1ExamplePanel({
    super.key,
    required this.component,
    required this.enabled,
  });
  final String component;
  final bool enabled;
  @override
  State<P1ExamplePanel> createState() => _P1ExamplePanelState();
}

class _P1ExamplePanelState extends State<P1ExamplePanel> {
  String? _radio = 'all';
  SxxwCheckState _mixed = SxxwCheckState.mixed;
  double _slider = 3, _progress = .35;
  int _requests = 0,
      _reselects = 0,
      _starts = 0,
      _ends = 0,
      _cancels = 0,
      _count = 12,
      _actions = 0;
  bool _accept = true,
      _discrete = true,
      _indeterminate = false,
      _showZero = false,
      _readOnly = false,
      _localized = false;
  SxxwCivilDate? _date = SxxwCivilDate(2026, 12, 3);
  SxxwCivilDateRange? _range = SxxwCivilDateRange(
    SxxwCivilDate(2026, 12, 3),
    SxxwCivilDate(2026, 12, 5),
  );
  final _popup = SxxwPopupController<String>();
  final _number = TextEditingController(text: '1,234.50');
  final _first = TextEditingController(text: '中文输入保留');
  final _second = TextEditingController(text: '第二项');
  late final _constraints = SxxwDateConstraints(
    min: SxxwCivilDate(2026, 12, 1),
    max: SxxwCivilDate(2027, 1, 31),
    disabledDates: [SxxwCivilDate(2026, 12, 8)],
  );
  String _raw = '1234.50', _result = '尚未操作';
  static const _weekdays = ['一', '二', '三', '四', '五', '六', '日'];
  String _month(int year, int month) => '$year年$month月';
  void _request(VoidCallback accepted) {
    setState(() {
      _requests++;
      if (_accept) accepted();
    });
  }

  void _dismiss<T>(SxxwDismissResult<T> result) {
    if (!mounted) return;
    setState(
      () => _result = switch (result.reason) {
        SxxwDismissReason.confirmed => '已确认',
        SxxwDismissReason.cancelled => '已取消',
        SxxwDismissReason.barrier => '已点击外部关闭',
        SxxwDismissReason.back => '已返回',
        SxxwDismissReason.programmatic => '已由按钮关闭',
        SxxwDismissReason.hostRemoved => '已离开页面',
      },
    );
  }

  @override
  void dispose() {
    _number.dispose();
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Widget _card(String title, Widget child, String caption) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SxxwCard(
          child: Padding(padding: const EdgeInsets.all(8), child: child),
        ),
        const SizedBox(height: 6),
        Text(
          caption,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.sxxwColors[SxxwColorToken.contentSecondary],
          ),
        ),
      ],
    ),
  );
  Widget get _acceptControl => SxxwCheckbox(
    value: _accept,
    label: '接受用户请求',
    onChanged: (v) => setState(() => _accept = v),
  );
  Widget _action(String label, VoidCallback action) => SxxwButton(
    onPressed: widget.enabled ? action : null,
    variant: SxxwButtonVariant.tonal,
    child: Text(label),
  );
  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    switch (widget.component) {
      case 'p1-radio':
        children.addAll([
          _card(
            '类型化单选',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _acceptControl,
                SxxwRadioGroup<String>(
                  semanticLabel: '展示内容',
                  enabled: widget.enabled,
                  options: const [
                    SxxwOption(value: 'all', label: '全部'),
                    SxxwOption(value: 'saved', label: '已保存'),
                    SxxwOption(value: 'disabled', label: '不可用', enabled: false),
                  ],
                  value: _radio,
                  onChanged: (v) => _request(() => _radio = v),
                  onReselect: (_) => setState(() => _reselects++),
                ),
                Text(
                  '当前：${_radio ?? '未选择'} · 选择请求：$_requests · 再次选择：$_reselects',
                ),
              ],
            ),
            '使用方向键、Home/End或点击操作；禁用项不接收请求。',
          ),
          _card(
            '外部更新',
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _action('程序选择已保存', () => setState(() => _radio = 'saved')),
                _action('设置失配值', () => setState(() => _radio = 'missing')),
                _action('清空选择', () => setState(() => _radio = null)),
              ],
            ),
            '程序更新不增加选择请求。',
          ),
        ]);
      case 'p1-mixed':
        children.add(
          _card(
            '明确三态',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _acceptControl,
                SxxwMixedCheckbox(
                  value: _mixed,
                  label: '批量选择',
                  enabled: widget.enabled,
                  onChanged: (v) => _request(() => _mixed = v),
                ),
                Text(
                  '当前：${switch (_mixed) {
                    SxxwCheckState.unchecked => '未选择',
                    SxxwCheckState.checked => '已选择',
                    SxxwCheckState.mixed => '部分选择',
                  }} · 请求：$_requests',
                ),
                _action(
                  '程序设置部分选择',
                  () => setState(() => _mixed = SxxwCheckState.mixed),
                ),
              ],
            ),
            '循环为未选择→已选择→部分选择→未选择，横线与读屏状态一致。',
          ),
        );
      case 'p1-slider':
        children.addAll([
          _card(
            '连续与离散',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _acceptControl,
                SxxwCheckbox(
                  value: _discrete,
                  label: '使用离散步长3',
                  onChanged: (v) => setState(() => _discrete = v),
                ),
                SxxwSlider(
                  key: const ValueKey('p1-example-slider'),
                  value: _slider,
                  min: 0,
                  max: 10,
                  step: _discrete ? 3 : null,
                  enabled: widget.enabled,
                  semanticLabel: '示例数值',
                  labelBuilder: (v) => v.toStringAsFixed(_discrete ? 0 : 2),
                  onChanged: (v) => _request(() => _slider = v),
                  onChangeStart: (_) => setState(() => _starts++),
                  onChangeEnd: (_) => setState(() => _ends++),
                  onChangeCancel: (_) => setState(() => _cancels++),
                ),
                Text(
                  '已提交：${_slider.toStringAsFixed(2)} · 开始：$_starts · 变化：$_requests · 结束：$_ends · 取消：$_cancels',
                ),
                const SizedBox(height: 8),
                _action('程序设置最大值10', () => setState(() => _slider = 10)),
              ],
            ),
            '离散网格0/3/6/9/10包含最大端点；不接受请求时释放后回到宿主值。',
          ),
        ]);
      case 'p1-date':
        children.addAll([
          _card(
            '锚定单日选择',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _acceptControl,
                SxxwDatePicker(
                  value: _date,
                  displayMonth: SxxwCivilDate(2026, 12, 1),
                  placeholder: '选择日期',
                  enabled: widget.enabled,
                  constraints: _constraints,
                  weekdayLabels: _weekdays,
                  monthLabelBuilder: _month,
                  confirmLabel: '确认',
                  cancelLabel: '取消',
                  onChanged: (v) => _request(() => _date = v),
                  onDismissed: _dismiss,
                ),
                Text('已提交：${_date ?? '空'} · 请求：$_requests · $_result'),
              ],
            ),
            '12月8日不可选择；修改草稿后确认，取消不会写回。',
          ),
          _card(
            '同一日历的内联使用',
            SxxwDateCalendar(
              value: _date,
              displayMonth: SxxwCivilDate(2026, 12, 1),
              constraints: _constraints,
              enabled: widget.enabled,
              weekdayLabels: _weekdays,
              monthLabelBuilder: _month,
              confirmLabel: '确认',
              cancelLabel: '取消',
              onChanged: (v) => _request(() => _date = v),
            ),
            '切换明暗与同值重建保留草稿；宿主拒绝后回读已提交日期。',
          ),
        ]);
      case 'p1-date-range':
        children.addAll([
          _card(
            '锚定范围选择',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _acceptControl,
                SxxwDateRangePicker(
                  value: _range,
                  displayMonth: SxxwCivilDate(2026, 12, 1),
                  placeholder: '选择日期范围',
                  enabled: widget.enabled,
                  constraints: _constraints,
                  weekdayLabels: _weekdays,
                  monthLabelBuilder: _month,
                  confirmLabel: '确认',
                  cancelLabel: '取消',
                  onChanged: (v) => _request(() => _range = v),
                  onDismissed: _dismiss,
                ),
                Text('已提交：${_range ?? '空'} · 请求：$_requests · $_result'),
              ],
            ),
            '第二次点到更早日期会重设起点；区间不能跨过12月8日。',
          ),
          _card(
            '范围草稿',
            SxxwDateRangeCalendar(
              value: _range,
              displayMonth: SxxwCivilDate(2026, 12, 1),
              constraints: _constraints,
              enabled: widget.enabled,
              weekdayLabels: _weekdays,
              monthLabelBuilder: _month,
              confirmLabel: '确认',
              cancelLabel: '取消',
              onChanged: (v) => _request(() => _range = v),
            ),
            '同日范围合法；完整有效草稿才可确认。',
          ),
        ]);
      case 'p1-popup':
        children.add(
          _card(
            '可交互 Popover',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SxxwPopover<String>(
                  controller: _popup,
                  enabled: widget.enabled,
                  semanticLabel: '打开内容选择',
                  popupBuilder: (context) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('选择展示方式'),
                      TextButton(
                        onPressed: () =>
                            SxxwPopup.of<String>(context).confirm('列表'),
                        child: const Text('列表'),
                      ),
                      TextButton(
                        onPressed: () =>
                            SxxwPopup.of<String>(context).confirm('网格'),
                        child: const Text('网格'),
                      ),
                    ],
                  ),
                  onDismissed: (v) {
                    _dismiss(v);
                    if (v.isConfirmed)
                      setState(() => _result = '选择：${v.value}');
                  },
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('点击选择展示方式'),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    _action('手动打开', _popup.open),
                    _action('手动关闭', _popup.close),
                  ],
                ),
                Text(_result),
              ],
            ),
            '自然测量和上下换边；Esc、返回和外部点击均能关闭并恢复焦点。',
          ),
        );
      case 'p1-tooltip':
        children.add(
          _card(
            '触屏可达的信息提示',
            SxxwTooltip(
              message: '此处提供补充说明，点击外部或按Esc关闭。',
              enabled: widget.enabled,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline, size: 16),
                    SizedBox(width: 8),
                    Text('查看补充说明'),
                  ],
                ),
              ),
            ),
            '点击或使用键盘展开；不依赖鼠标悬停，不使用对话框替代提示。',
          ),
        );
      case 'p1-progress':
        children.add(
          _card(
            '确定与不定进度',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SxxwCheckbox(
                  value: _indeterminate,
                  label: '不定模式',
                  onChanged: (v) => setState(() => _indeterminate = v),
                ),
                SxxwLinearProgress(
                  value: _indeterminate ? null : _progress,
                  semanticLabel: '线形任务进度',
                ),
                const SizedBox(height: 20),
                SxxwCircularProgress(
                  value: _indeterminate ? null : _progress,
                  semanticLabel: '圆形任务进度',
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _action('设为0%', () => setState(() => _progress = 0)),
                    _action('设为35%', () => setState(() => _progress = .35)),
                    _action('设为100%', () => setState(() => _progress = 1)),
                  ],
                ),
              ],
            ),
            '确定值平滑续接；不定模式不显示虚构百分比，减少动画时仍可见。',
          ),
        );
      case 'p1-count-badge':
        children.add(
          _card(
            '计数与圆点',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SxxwCountBadge(
                      count: _count,
                      showZero: _showZero,
                      semanticLabel: '$_count项未读内容',
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.notifications_none),
                      ),
                    ),
                    SxxwCountBadge.dot(
                      semanticLabel: '有新内容',
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.mail_outline),
                      ),
                    ),
                    SxxwCountBadge(count: 128, semanticLabel: '128项内容'),
                  ],
                ),
                SxxwCheckbox(
                  value: _showZero,
                  label: '显示零值',
                  onChanged: (v) => setState(() => _showZero = v),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _action('增加数量', () => setState(() => _count++)),
                    _action('设为零', () => setState(() => _count = 0)),
                  ],
                ),
              ],
            ),
            '超出默认99显示99+；隐藏角标保留宿主内容和操作。',
          ),
        );
      case 'p1-input-combinations':
        children.addAll([
          _card(
            '数字串与局部动作',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SxxwCheckbox(
                  value: _readOnly,
                  label: '只读',
                  onChanged: (v) => setState(() => _readOnly = v),
                ),
                SxxwCheckbox(
                  value: _localized,
                  label: '使用点分组/逗号小数',
                  onChanged: (v) => setState(() => _localized = v),
                ),
                SxxwNumberInput(
                  controller: _number,
                  label: '数值文本',
                  clearable: true,
                  clearLabel: '清除数字',
                  enabled: widget.enabled,
                  readOnly: _readOnly,
                  numberFormat: SxxwInputNumberFormat(
                    groupSeparator: _localized ? '.' : ',',
                    decimalSeparator: _localized ? ',' : '.',
                  ),
                  onChanged: (v) => setState(() => _raw = v),
                  suffix: SxxwInputAction(
                    semanticLabel: '执行局部动作',
                    icon: Icons.more_horiz,
                    enabled: widget.enabled,
                    readOnly: _readOnly,
                    onPressed: () => setState(() => _actions++),
                  ),
                ),
                Text('原始值：$_raw · 局部动作：$_actions'),
              ],
            ),
            '仅做显示分组和规范字符串转换；保留输入法与选区，不做金额计算。',
          ),
          _card(
            '输入对',
            SxxwInputPair(
              first: SxxwInput(
                controller: _first,
                label: '第一项',
                enabled: widget.enabled,
              ),
              second: SxxwInput(
                controller: _second,
                label: '第二项',
                enabled: widget.enabled,
              ),
            ),
            '宽度不足时整块换行，保留两个编辑对象及各自输入。',
          ),
        ]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

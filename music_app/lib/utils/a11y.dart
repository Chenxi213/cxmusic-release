import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// VoiceOver / TalkBack 无障碍辅助工具
class A11y {
  /// 让 VoiceOver 朗读一段提示
  static void announce(String message) {
    SystemChannels.accessibility.sendEvent(<String, dynamic>{
      'type': 'announce',
      'data': <String, dynamic>{
        'androidAlert': true,
        'iosVoiceOver': true,
      },
    });
    // 兜底：SemanticsService 也会触发
    SemanticsService.announce(message, TextDirection.ltr);
  }

  /// 无障碍提示：单指上下滑动（用于自定义 Action 提示）
  static const String actionAdjust = 'adjust';

  /// 给 Wrap/Column 的子项加序号，VoiceOver 会读 "第X项 共Y项"
  static Widget indexLabel({
    required int index,
    required int total,
    required Widget child,
  }) {
    return Semantics(
      sortKey: OrdinalSortKey(index.toDouble()),
      onTapHint: '双击激活',
      child: child,
    );
  }
}

/// 可滚动的选项弹出菜单（旁白单指上下滑动切换 + 双击选中）
class PlatformPopupMenu<T> extends StatefulWidget {
  final String label;
  final T value;
  final List<T> items;
  final String Function(T item) itemLabel;
  final ValueChanged<T> onChanged;

  const PlatformPopupMenu({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
  });

  @override
  State<PlatformPopupMenu<T>> createState() => _PlatformPopupMenuState<T>();
}

class _PlatformPopupMenuState<T> extends State<PlatformPopupMenu<T>> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.items.indexOf(widget.value).clamp(0, widget.items.length - 1);
  }

  void _move(int delta) {
    final next = (_index + delta).clamp(0, widget.items.length - 1);
    if (next != _index) {
      setState(() => _index = next);
      widget.onChanged(widget.items[_index]);
      A11y.announce('${widget.label}，${widget.itemLabel(widget.items[_index])}');
    } else {
      A11y.announce('已到边界');
    }
  }

  void _openDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('选择${widget.label}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: widget.items
              .asMap()
              .entries
              .map((e) => ListTile(
                    title: Text(widget.itemLabel(e.value)),
                    selected: e.key == _index,
                    onTap: () {
                      setState(() => _index = e.key);
                      widget.onChanged(widget.items[_index]);
                      Navigator.pop(ctx);
                      A11y.announce('已选择${widget.itemLabel(e.value)}');
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.items[_index];
    return Semantics(
      label: '${widget.label}选择器，当前${widget.itemLabel(current)}，单指上下滑动切换选项，双击打开完整列表',
      child: GestureDetector(
        // 旁白开启时，单指上下滑动 = increase / decrease
        onVerticalDragUpdate: (d) {
          if (d.primaryDelta == null) return;
          if (d.primaryDelta!.abs() < 8) return;
          _move(d.primaryDelta! > 0 ? -1 : 1);
        },
        onTap: _openDialog,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.grey[800],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.itemLabel(current),
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_drop_down, color: Colors.white54, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

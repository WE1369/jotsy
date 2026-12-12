import 'package:flutter/services.dart';

import 'style.dart';
import 'model.dart';

extension KindStyle on Kind {
  String get title => switch (this) {
    Kind.task => '任务',
    Kind.note => '笔记',
    Kind.event => '事件',
  };
  String get prompt => switch (this) {
    Kind.task => '要完成什么？',
    Kind.note => '记下此刻的想法…',
    Kind.event => '有什么安排？',
  };
  Color color(Paper p) => switch (this) {
    Kind.task => p.accent,
    Kind.note => p.violet,
    Kind.event => p.orange,
  };
  IconData get icon => switch (this) {
    Kind.task => LucideIcons.square,
    Kind.note => LucideIcons.minus,
    Kind.event => LucideIcons.circle,
  };
}

class Bullet extends StatelessWidget {
  final Kind kind;
  final bool done;
  final bool moved;
  final double size;
  const Bullet(
    this.kind, {
    super.key,
    this.done = false,
    this.moved = false,
    this.size = 20,
  });
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    if (moved) return Icon(LucideIcons.arrowRight, size: size, color: p.sub);
    if (kind == Kind.note) {
      return Container(
        width: size * .82,
        height: 2.4,
        decoration: BoxDecoration(
          color: p.violet,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    final isEvent = kind == Kind.event;
    final w = size * (isEvent ? .76 : .94);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      height: w,
      width: w,
      decoration: BoxDecoration(
        shape: isEvent ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isEvent ? null : BorderRadius.circular(size * .27),
        border: Border.all(color: kind.color(p), width: isEvent ? 2.15 : 1.7),
        color: done ? p.accent : null,
      ),
      child: done
          ? Icon(LucideIcons.check, size: size * .72, color: p.onAccent)
          : null,
    );
  }
}

Future<DateTime?> compose(
  BuildContext context,
  Journal journal,
  DateTime day, {
  Entry? entry,
  Kind kind = Kind.task,
  String? tag,
}) => showModalBottomSheet<DateTime>(
  context: context,
  useSafeArea: true,
  isDismissible: false,
  enableDrag: false,
  isScrollControlled: true,
  builder: (ctx) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(21, 14, 21, 14),
        child: _Compose(
          journal: journal,
          day: day,
          entry: entry,
          kind: kind,
          tag: tag,
        ),
      ),
    ),
  ),
);

class _Compose extends StatefulWidget {
  final Journal journal;
  final DateTime day;
  final Kind kind;
  final Entry? entry;
  final String? tag;
  const _Compose({
    required this.journal,
    required this.day,
    required this.kind,
    this.entry,
    this.tag,
  });
  @override
  State<_Compose> createState() => _ComposeState();
}

class _ComposeState extends State<_Compose> {
  late final _text = TextEditingController(
    text: widget.entry?.text ?? (widget.tag == null ? '' : '#${widget.tag} '),
  );
  late Kind _kind = widget.entry?.kind ?? widget.kind;
  late bool _star = widget.entry?.starred ?? false;
  late DateTime _date = widget.day;
  late int? _time = widget.entry?.minute;
  final _focus = FocusNode();
  DateTime? _last;
  bool get _editing => widget.entry != null;
  bool get _dirty =>
      _text.text.trim() !=
          (widget.entry?.text ?? (widget.tag == null ? '' : '#${widget.tag}'))
              .trim() ||
      (_editing &&
          (_kind != widget.entry!.kind ||
              _star != widget.entry!.starred ||
              _time != widget.entry!.minute ||
              !same(_date, widget.day)));

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_dirty && !await confirm(context, '舍弃未保存的内容？', '之前保存的记录会保留。', '舍弃')) {
      return;
    }
    if (mounted) Navigator.pop(context, _last);
  }

  void _save({bool again = false}) {
    if (_text.text.trim().isEmpty) return;
    widget.journal.save(
      id: widget.entry?.id,
      day: _date,
      text: _text.text,
      kind: _kind,
      minute: _time,
      starred: _star,
    );
    HapticFeedback.lightImpact();
    if (!again) {
      Navigator.pop(context, _date);
      return;
    }
    setState(() {
      _text.clear();
      _time = null;
      _star = false;
      _last = _date;
    });
    _focus.requestFocus();
  }

  void _insert(String value) {
    final selection = _text.selection;
    final i = selection.isValid ? selection.start : _text.text.length;
    final j = selection.isValid ? selection.end : i;
    final gap = i > 0 && _text.text.substring(i - 1, i).trim().isNotEmpty
        ? ' '
        : '';
    final str = '$gap#$value${value.isEmpty ? '' : ' '}';
    _text.value = TextEditingValue(
      text: _text.text.replaceRange(i, j, str),
      selection: TextSelection.collapsed(offset: i + str.length),
    );
    _focus.requestFocus();
  }

  Future<void> _tags() async {
    final tags = widget.journal.entries.reversed.expand((e) => e.tags).toSet();
    if (tags.isEmpty) {
      _insert('');
      return;
    }
    final choice = await sheet<String>(
      context,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading(ctx, '标签', size: 23),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(
                avatar: const Icon(LucideIcons.plus, size: 16),
                label: const Text('新标签'),
                onPressed: () => Navigator.pop(ctx, ''),
              ),
              for (final tag in tags)
                ActionChip(
                  label: Text('#$tag', overflow: TextOverflow.ellipsis),
                  onPressed: () => Navigator.pop(ctx, tag),
                ),
            ],
          ),
        ],
      ),
    );
    if (mounted && choice != null) _insert(choice);
  }

  Future<void> _timePicker() async {
    final old = _time;
    final time = await showTimePicker(
      context: context,
      initialTime: old == null
          ? TimeOfDay.now()
          : TimeOfDay(hour: old ~/ 60, minute: old % 60),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (mounted && time != null) {
      setState(() => _time = time.hour * 60 + time.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return PopScope<DateTime>(
      canPop: !_dirty && _last == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _close();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Even with a tall keyboard and large type, keep saving within reach.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: heading(
                          context,
                          _editing ? '编辑记录' : '快速记录',
                          size: 23,
                        ),
                      ),
                      IconButton(
                        tooltip: _star ? '取消收藏' : '收藏',
                        isSelected: _star,
                        onPressed: () => setState(() => _star = !_star),
                        icon: Icon(LucideIcons.star, color: p.sub),
                        selectedIcon: Icon(
                          Icons.star_rounded,
                          color: p.gold,
                          size: 26,
                        ),
                      ),
                      IconButton(
                        tooltip: '关闭',
                        onPressed: _close,
                        icon: const Icon(LucideIcons.x),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final k in Kind.values)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Material(
                              color: _kind == k
                                  ? k
                                        .color(p)
                                        .withValues(alpha: p.dark ? .22 : .12)
                                  : p.card,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                onTap: () => setState(() => _kind = k),
                                borderRadius: BorderRadius.circular(14),
                                child: Semantics(
                                  selected: _kind == k,
                                  child: SizedBox(
                                    height: 46,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const SizedBox(width: 6),
                                          SizedBox(
                                            width: 18,
                                            child: Center(
                                              child: Bullet(k, size: 16),
                                            ),
                                          ),
                                          const SizedBox(width: 7),
                                          Text(
                                            k.title,
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: _kind == k
                                                  ? k.color(p)
                                                  : p.sub,
                                              fontWeight: _kind == k
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  TextField(
                    controller: _text,
                    focusNode: _focus,
                    autofocus: true,
                    minLines: 2,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(color: p.ink, fontSize: 18, height: 1.55),
                    textInputAction: TextInputAction.newline,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      hintText: _kind.prompt,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 4,
                      ),
                    ),
                  ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 1,
                    children: [
                      TextButton.icon(
                        onPressed: () async {
                          final picked = await pickDay(context, _date);
                          if (mounted && picked != null) {
                            setState(() => _date = picked);
                          }
                        },
                        icon: const Icon(LucideIcons.calendarDays, size: 17),
                        label: Text(
                          same(_date, DateTime.now())
                              ? '今天'
                              : (_date.year == DateTime.now().year
                                    ? dateText(_date)
                                    : fullDate(_date)),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _timePicker,
                        icon: const Icon(LucideIcons.clock3, size: 17),
                        label: Text(_time == null ? '时间' : clock(_time!)),
                      ),
                      if (_time != null)
                        IconButton(
                          tooltip: '清除时间',
                          onPressed: () => setState(() => _time = null),
                          icon: const Icon(LucideIcons.circleX, size: 17),
                        ),
                      TextButton.icon(
                        onPressed: _tags,
                        icon: const Icon(LucideIcons.hash, size: 17),
                        label: const Text('标签'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (!_editing) ...[
                Expanded(
                  child: TextButton(
                    onPressed: _text.text.trim().isEmpty
                        ? null
                        : () => _save(again: true),
                    child: FittedBox(
                      child: Text(
                        _last == null || _text.text.trim().isNotEmpty
                            ? '保存并继续'
                            : '已保存',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: _text.text.trim().isEmpty ? null : _save,
                  child: const Text('保存'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

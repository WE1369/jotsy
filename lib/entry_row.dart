import 'package:flutter/services.dart';

import 'style.dart';
import 'model.dart';
import 'compose.dart';

typedef OpenDay = void Function(DateTime day);

void offerUndo(BuildContext context, Journal j, String message) {
  final entries = j.entries;
  final habits = j.habits;
  notifyUser(
    context,
    message,
    undo: () {
      if (identical(j.entries, entries) &&
          identical(j.habits, habits) &&
          j.canUndo) {
        j.undo();
      } else if (context.mounted) {
        notifyUser(context, '有新改动，无法撤销这一步');
      }
    },
  );
}

Future<void> migrateTask(BuildContext context, Journal j, Entry entry) async {
  final today = dayOnly(DateTime.now());
  final tomorrow = offsetDay(today, 1);
  final nextWeek = offsetDay(firstWeekday(today, j.sunday), 7);
  final options = <DateTime, String>{
    today: '今天',
    tomorrow: '明天',
    if (nextWeek != tomorrow) nextWeek: '下周${week[nextWeek.weekday - 1]}',
  };
  options.remove(entry.day);
  final date = await sheet<DateTime>(
    context,
    (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(ctx, '迁移任务', size: 23),
        const SizedBox(height: 8),
        Text(
          entry.text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Paper.of(ctx).sub),
        ),
        const SizedBox(height: 12),
        for (final kv in options.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.arrowRight),
            title: Text(kv.value),
            trailing: Text(dateText(kv.key)),
            onTap: () => Navigator.pop(ctx, kv.key),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(LucideIcons.calendarDays),
          title: const Text('选择其他日期'),
          onTap: () async {
            final chosen = await pickDay(ctx, entry.day);
            if (ctx.mounted && chosen != null) Navigator.pop(ctx, chosen);
          },
        ),
      ],
    ),
  );
  if (date == null || !context.mounted) return;
  if (same(date, entry.day)) {
    notifyUser(context, '已经在这一天了');
    return;
  }
  if (!j.entries.contains(entry)) return;
  j.migrate(entry.id, date);
  offerUndo(context, j, '已迁移到 ${fullDate(date)}');
}

class EntryRow extends StatelessWidget {
  final Journal journal;
  final Entry entry;
  final OpenDay go;
  final bool dated;
  final int? reorder;
  const EntryRow({
    super.key,
    required this.journal,
    required this.entry,
    required this.go,
    this.dated = false,
    this.reorder,
  });
  bool get moved => entry.movedTo != null;
  bool get pending => entry.kind == Kind.task && !entry.done && !moved;
  Future<void> _edit(BuildContext context) async {
    if (moved) {
      go(entry.movedTo!);
      return;
    }
    final date = await compose(context, journal, entry.day, entry: entry);
    if (context.mounted && date != null && !same(date, entry.day)) go(date);
  }

  Future<void> _actions(BuildContext context) async {
    final p = Paper.of(context);
    HapticFeedback.selectionClick();
    final action = await sheet<String>(
      context,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            entry.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 10),
          for (final option in [
            if (dated)
              ('day', LucideIcons.bookOpen, '打开 ${dateText(entry.day)} 的日志'),
            if (!moved) ('edit', LucideIcons.pencil, '编辑记录'),
            if (pending) ('move', LucideIcons.arrowRight, '迁移任务'),
            if (!moved)
              ('star', LucideIcons.star, entry.starred ? '取消收藏' : '收藏'),
            ('copy', LucideIcons.copy, '复制文字'),
            ('delete', LucideIcons.trash2, '删除记录'),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                option.$2,
                color: option.$1 == 'delete' ? p.orange : p.ink,
              ),
              title: Text(
                option.$3,
                style: TextStyle(
                  color: option.$1 == 'delete' ? p.orange : p.ink,
                ),
              ),
              onTap: () => Navigator.pop(ctx, option.$1),
            ),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'day':
        go(entry.day);
      case 'edit':
        await _edit(context);
      case 'star':
        journal.star(entry.id);
      case 'move':
        await migrateTask(context, journal, entry);
      case 'copy':
        await Clipboard.setData(ClipboardData(text: entry.text));
        if (context.mounted) notifyUser(context, '已复制');
      case 'delete':
        if (await confirm(
              context,
              '删除这条记录？',
              moved ? '只删除迁移痕迹，目标日期的任务会保留。' : '删除后可在提示消失前撤销。',
              '删除',
            ) &&
            context.mounted) {
          journal.remove(entry.id);
          offerUndo(context, journal, '记录已删除');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final inactive = entry.done || moved;
    final color = inactive ? p.sub : p.ink;
    final meta = <String>[
      if (dated)
        entry.day.year == DateTime.now().year
            ? dateText(entry.day)
            : fullDate(entry.day),
      if (moved)
        '已迁至 ${dateText(entry.movedTo!)}'
      else if (entry.movedFrom != null)
        '迁自 ${dateText(entry.movedFrom!)}',
    ];
    final toggle = entry.kind == Kind.task && !moved;
    final indent = entry.text.length > 500
        ? entry.text.characters.take(500).toString()
        : entry.text;
    final tagRx = RegExp(
      r'[#＃][\p{L}\p{N}_][\p{L}\p{M}\p{N}_-]*',
      unicode: true,
    );
    final spans = <InlineSpan>[];
    int i = 0;
    if (entry.minute != null) {
      spans.add(
        TextSpan(
          text: '${clock(entry.minute!)}  ',
          style: TextStyle(
            color: inactive ? p.sub : entry.kind.color(p),
            fontWeight: FontWeight.w600,
            fontSize: 14,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }
    for (final match in tagRx.allMatches(indent)) {
      spans.add(TextSpan(text: indent.substring(i, match.start)));
      spans.add(
        TextSpan(
          text: match.group(0),
          style: TextStyle(
            fontSize: 14,
            color: inactive ? p.sub : p.accent,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
      i = match.end;
    }
    spans.add(
      TextSpan(
        text:
            indent.substring(i) +
            (indent.length < entry.text.length ? '…' : ''),
      ),
    );
    final bullet = Center(
      child: Bullet(entry.kind, done: entry.done, moved: moved),
    );
    return Material(
      color: p.bg,
      child: InkWell(
        onTap: reorder == null ? () => _edit(context) : null,
        onLongPress: reorder == null ? () => _actions(context) : null,
        child: Padding(
          padding: const EdgeInsets.only(left: 9, right: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                height: 56,
                child: toggle && reorder == null
                    ? Semantics(
                        checked: entry.done,
                        button: true,
                        label: entry.done ? '标为未完成' : '完成任务',
                        child: InkResponse(
                          radius: 23,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            journal.toggle(entry.id);
                          },
                          child: bullet,
                        ),
                      )
                    : bullet,
              ),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(width: .8, color: p.line),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(2, 15, 2, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(
                                TextSpan(children: spans),
                                maxLines: dated ? 3 : 6,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  color: color,
                                  fontSize: 16,
                                  height: 1.56,
                                  decoration: inactive
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: p.sub,
                                ),
                              ),
                              if (meta.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    meta.join('  ·  '),
                                    style: TextStyle(
                                      color: p.sub,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (reorder != null)
                        ReorderableDragStartListener(
                          index: reorder!,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Icon(LucideIcons.gripVertical, color: p.sub),
                          ),
                        )
                      else if (entry.starred && !moved)
                        IconButton(
                          tooltip: '取消收藏',
                          onPressed: () => journal.star(entry.id),
                          icon: Icon(
                            Icons.star_rounded,
                            size: 23,
                            color: p.gold,
                          ),
                        )
                      else if (moved)
                        IconButton(
                          tooltip: '查看迁移日期',
                          onPressed: () => go(entry.movedTo!),
                          icon: Icon(
                            LucideIcons.arrowUpRight,
                            size: 17,
                            color: p.sub,
                          ),
                        )
                      else
                        IconButton(
                          tooltip: '记录操作',
                          onPressed: () => _actions(context),
                          icon: Icon(
                            LucideIcons.ellipsis,
                            size: 18,
                            color: p.sub.withValues(alpha: .78),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

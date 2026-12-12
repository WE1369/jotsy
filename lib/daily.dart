import 'style.dart';
import 'model.dart';
import 'compose.dart';
import 'entry_row.dart';
import 'masthead.dart';
import 'settings.dart';

enum ViewMode { all, open, sort }

class Daily extends StatefulWidget {
  final DateTime day, today;
  final Journal journal;
  final OpenDay go;
  final VoidCallback search;
  final VoidCallback review, showMonth;
  const Daily({
    super.key,
    required this.journal,
    required this.day,
    required this.today,
    required this.go,
    required this.search,
    required this.review,
    required this.showMonth,
  });
  @override
  State<Daily> createState() => _DailyState();
}

class _DailyState extends State<Daily> {
  ViewMode _view = ViewMode.all;
  @override
  void didUpdateWidget(Daily oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.day != widget.day) _view = ViewMode.all;
  }

  DateTime get day => widget.day;
  Journal get journal => widget.journal;
  Future<void> _new(Kind kind) async {
    final date = await compose(context, journal, day, kind: kind);
    if (mounted && date != null && date != day) widget.go(date);
  }

  Future<void> _pick() async {
    final date = await pickDay(context, day);
    if (date != null && mounted) widget.go(date);
  }

  Future<void> _options() async {
    final value = await sheet<ViewMode>(
      context,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(ctx, '显示方式', size: 22),
          const SizedBox(height: 8),
          for (final opt in [
            (ViewMode.all, LucideIcons.list, '全部记录'),
            (ViewMode.open, LucideIcons.circleDashed, '只看待办'),
            (ViewMode.sort, LucideIcons.gripVertical, '手动排序'),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(opt.$2),
              title: Text(opt.$3),
              onTap: () => Navigator.pop(ctx, opt.$1),
              trailing: _view == opt.$1
                  ? Icon(LucideIcons.check, color: Paper.of(ctx).accent)
                  : null,
            ),
        ],
      ),
    );
    if (value != null && mounted) setState(() => _view = value);
  }

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final all = journal.onDay(day);
    final tasks = all.where((e) => e.kind == Kind.task && e.movedTo == null);
    final done = tasks.where((e) => e.done).length;
    final count = tasks.length;
    final isToday = same(day, widget.today);
    final review = isToday
        ? journal.entries
              .where(
                (e) =>
                    e.day.isBefore(day) &&
                    e.kind == Kind.task &&
                    !e.done &&
                    e.movedTo == null,
              )
              .length
        : 0;
    final sorting = _view == ViewMode.sort;
    final pending = _view == ViewMode.open;
    final items = pending ? tasks.where((e) => !e.done).toList() : all;
    final title = pending
        ? '待办任务'
        : isToday
        ? '今日记录'
        : '每日记录';
    return GestureDetector(
      onHorizontalDragEnd: sorting
          ? null
          : (details) {
              final speed = details.primaryVelocity ?? 0;
              if (speed.abs() < 120) return;
              widget.go(offsetDay(day, speed > 0 ? -1 : 1));
            },
      child: CustomScrollView(
        key: ValueKey(day),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: GestureDetector(
              onHorizontalDragEnd: (details) {
                final speed = details.primaryVelocity ?? 0;
                if (speed.abs() > 120) {
                  widget.go(offsetDay(day, speed > 0 ? -7 : 7));
                }
              },
              child: Column(
                children: [
                  Masthead(
                    journal: journal,
                    onMonth: widget.showMonth,
                    day: day,
                    today: widget.today,
                    onSettings: () => openSettings(context, journal),
                    onSearch: widget.search,
                    onDate: _pick,
                    onToday: () => widget.go(widget.today),
                  ),
                  WeekStrip(
                    day: day,
                    today: widget.today,
                    journal: journal,
                    onDay: widget.go,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22),
                    child: Divider(),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 12, 3),
              child: Row(
                children: [
                  Expanded(
                    child: heading(context, sorting ? '手动排序' : title, size: 23),
                  ),
                  if (count > 0 && !sorting) ...[
                    Semantics(
                      label: '任务完成 $done / $count',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              value: done / count,
                              strokeWidth: 2.7,
                              strokeCap: StrokeCap.round,
                              color: p.accent,
                              backgroundColor: p.soft,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            '$done / $count',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.sub,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  if (sorting || pending)
                    TextButton(
                      onPressed: () => setState(() => _view = ViewMode.all),
                      child: Text(sorting ? '完成' : '全部'),
                    )
                  else if (all.isNotEmpty)
                    IconButton(
                      onPressed: _options,
                      tooltip: '筛选与排序',
                      icon: const Icon(LucideIcons.listFilter, size: 21),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
            ),
          ),
          if (sorting)
            SliverReorderableList(
              itemCount: items.length,
              itemBuilder: (context, i) => EntryRow(
                key: ValueKey(items[i].id),
                journal: journal,
                entry: items[i],
                go: widget.go,
                reorder: i,
              ),
              onReorderItem: (a, b) => journal.reorder(day, a, b),
            )
          else if (items.isNotEmpty)
            SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) => EntryRow(
                key: ValueKey(items[i].id),
                journal: journal,
                entry: items[i],
                go: widget.go,
              ),
            )
          else if (pending)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Center(
                  child: Text('这一天没有待办任务', style: TextStyle(color: p.sub)),
                ),
              ),
            )
          else
            SliverToBoxAdapter(child: _BlankDay(onStart: _new)),
          if (review > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Material(
                  color: p.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: widget.review,
                    leading: Icon(
                      LucideIcons.history,
                      color: p.accent,
                      size: 20,
                    ),
                    title: Text(
                      '之前还有 $review 项待办',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: p.ink,
                        fontSize: 14,
                      ),
                    ),
                    trailing: Icon(
                      LucideIcons.chevronRight,
                      color: p.sub,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          if (!sorting && !pending && all.isNotEmpty)
            SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(19, 7, 0, 0),
                  child: TextButton.icon(
                    onPressed: () => _new(Kind.task),
                    icon: Icon(LucideIcons.plus, size: 19, color: p.sub),
                    label: Text(
                      '添加记录',
                      style: TextStyle(color: p.sub, fontSize: 14),
                    ),
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 38)),
        ],
      ),
    );
  }
}

class _BlankDay extends StatelessWidget {
  final ValueChanged<Kind> onStart;
  const _BlankDay({required this.onStart});
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 22, right: 21),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 14),
            child: Text(
              '从一条简单的记录开始',
              style: TextStyle(fontSize: 14, color: p.sub),
            ),
          ),
          for (final (kind, hint) in [
            (Kind.task, '一件想完成的事'),
            (Kind.event, '一场约会或安排'),
            (Kind.note, '一个刚冒出的想法'),
          ])
            InkWell(
              onTap: () => onStart(kind),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.line, width: .8)),
                ),
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: kind
                            .color(p)
                            .withValues(alpha: p.dark ? .19 : .09),
                      ),
                      child: SizedBox.square(
                        dimension: 39,
                        child: Center(child: Bullet(kind, size: 19)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      kind.title,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        hint,
                        style: TextStyle(fontSize: 14, color: p.sub),
                      ),
                    ),
                    Icon(LucideIcons.plus, color: p.sub, size: 18),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

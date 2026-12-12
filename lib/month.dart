import 'model.dart';
import 'style.dart';
import 'entry_row.dart';
import 'compose.dart';

class MonthPage extends StatelessWidget {
  final Journal journal;
  final DateTime day, today;
  final OpenDay select, go;
  const MonthPage({
    super.key,
    required this.journal,
    required this.day,
    required this.today,
    required this.select,
    required this.go,
  });

  void _move(int n) {
    final first = DateTime(day.year, day.month + n, 1);
    final last = DateTime(first.year, first.month + 1, 0);
    final candidate = DateTime(first.year, first.month, day.day);
    select(candidate.isAfter(last) ? last : candidate);
  }

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final start = DateTime(day.year, day.month, 1);
    final first = firstWeekday(start, journal.sunday);
    final before = (start.weekday - (journal.sunday ? 0 : 1)) % 7;
    final cells =
        ((before + DateTime(day.year, day.month + 1, 0).day) / 7).ceil() * 7;
    final entries = journal.onDay(day);
    final count = entries
        .where((e) => e.kind == Kind.task && e.movedTo == null && !e.done)
        .length;
    final lineH = MediaQuery.textScalerOf(context).scale(16).clamp(16.0, 30.0);
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(21, 16, 11, 12),
              child: Row(
                children: [
                  Expanded(child: heading(context, '月历')),
                  if (!same(today, day))
                    TextButton(
                      onPressed: () => select(today),
                      child: const Text('今天'),
                    ),
                  IconButton(
                    tooltip: '上一月',
                    onPressed: () => _move(-1),
                    icon: const Icon(LucideIcons.chevronLeft),
                  ),
                  IconButton(
                    tooltip: '下一月',
                    onPressed: () => _move(1),
                    icon: const Icon(LucideIcons.chevronRight),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: GestureDetector(
              onHorizontalDragEnd: (details) {
                final speed = details.primaryVelocity ?? 0;
                if (speed.abs() > 120) _move(speed > 0 ? -1 : 1);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextButton(
                      onPressed: () async {
                        final d = await pickDay(context, day);
                        if (d != null && context.mounted) select(d);
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${day.year}年${day.month}月',
                            style: TextStyle(
                              fontSize: 19,
                              color: p.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(LucideIcons.chevronDown, color: p.sub, size: 17),
                        ],
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        for (int i = 0; i < 7; i++)
                          Expanded(
                            child: Center(
                              child: Text(
                                week[offsetDay(first, i).weekday - 1],
                                style: TextStyle(fontSize: 13, color: p.sub),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (int i = 0; i < cells; i += 7)
                      Row(
                        children: [
                          for (int j = 0; j < 7; j++)
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final d = offsetDay(first, i + j);
                                  final active = same(d, day);
                                  final now = same(d, today);
                                  final inside = d.month == day.month;
                                  final kinds = journal
                                      .onDay(d)
                                      .where((e) => e.movedTo == null)
                                      .map((e) => e.kind)
                                      .toSet();
                                  return Semantics(
                                    button: true,
                                    label:
                                        '${fullDate(d)}，${journal.onDay(d).length} 条',
                                    selected: active,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () => active ? go(d) : select(d),
                                      child: ExcludeSemantics(
                                        child: Container(
                                          height: 35 + lineH,
                                          margin: const EdgeInsets.all(1.5),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: active
                                                ? p.accent
                                                : now
                                                ? p.soft
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              15,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              FittedBox(
                                                child: Text(
                                                  d.day.toString(),
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    height: 1.25,
                                                    fontWeight: active || now
                                                        ? FontWeight.bold
                                                        : FontWeight.w500,
                                                    color: active
                                                        ? p.onAccent
                                                        : now
                                                        ? p.accent
                                                        : inside
                                                        ? p.ink
                                                        : p.sub.withValues(
                                                            alpha: .53,
                                                          ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              SizedBox(
                                                height: 4,
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    for (final kind
                                                        in Kind.values)
                                                      if (kinds.contains(kind))
                                                        Container(
                                                          width: 4,
                                                          height: 4,
                                                          margin:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 1.5,
                                                              ),
                                                          decoration:
                                                              BoxDecoration(
                                                                color: active
                                                                    ? p.onAccent
                                                                    : kind.color(
                                                                        p,
                                                                      ),
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                        ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 11),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final k in Kind.values)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.circle, size: 7, color: k.color(p)),
                                const SizedBox(width: 5),
                                Text(
                                  k.title,
                                  style: TextStyle(fontSize: 12, color: p.sub),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Divider(),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: InkWell(
              onTap: () => go(day),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 20, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${dateText(day)}  ·  ${weekday(day)}',
                            style: song(19, p.ink),
                          ),
                        ),
                      ),
                    ),
                    if (count > 0)
                      Text(
                        '$count 项待办',
                        style: TextStyle(color: p.accent, fontSize: 13),
                      ),
                    const SizedBox(width: 8),
                    Icon(LucideIcons.chevronRight, size: 17, color: p.sub),
                  ],
                ),
              ),
            ),
          ),
          if (entries.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
                child: Text(
                  '这一天还没有记录，点下方 ＋ 添加。',
                  style: TextStyle(color: p.sub, fontSize: 14),
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (ctx, i) => EntryRow(
                entry: entries[i],
                go: go,
                journal: journal,
                key: ValueKey(entries[i].id),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 38)),
        ],
      ),
    );
  }
}

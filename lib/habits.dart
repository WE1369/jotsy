import 'package:flutter/services.dart' show HapticFeedback;

import 'model.dart';
import 'style.dart';

List<Color> _palette(Paper p) => [
  p.green,
  p.orange,
  p.gold,
  p.violet,
  p.dark ? const Color(0xff97d6d4) : const Color(0xff327c82),
];

const _colorNames = ['松绿', '柿红', '琥珀', '藤紫', '湖青'];

Future<void> openHabitEditor(
  BuildContext context,
  Journal journal, {
  Habit? habit,
  String initialTitle = '',
  int initialColor = 0,
  DateTime? today,
}) async {
  await sheet<void>(
    context,
    (_) => _HabitForm(
      journal: journal,
      habit: habit,
      title: initialTitle,
      color: initialColor,
      today: today ?? dayOnly(DateTime.now()),
    ),
  );
}

class _HabitForm extends StatefulWidget {
  const _HabitForm({
    required this.journal,
    required this.habit,
    required this.title,
    required this.color,
    required this.today,
  });
  final Journal journal;
  final Habit? habit;
  final String title;
  final int color;
  final DateTime today;
  @override
  State<_HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends State<_HabitForm> {
  late final _title = TextEditingController(
    text: widget.habit?.title ?? widget.title,
  );
  late int _color = widget.habit?.color ?? widget.color;
  late DateTime _start = widget.habit?.start ?? widget.today;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    if (_title.text.trim().isEmpty) return;
    widget.journal.saveHabit(
      id: widget.habit?.id,
      title: _title.text.trim(),
      start: _start,
      color: _color,
    );
    Navigator.pop(context);
  }

  Future<void> _pickStart() async {
    final d = await showDatePicker(
      context: context,
      helpText: '开始日期',
      firstDate: DateTime(1),
      lastDate: widget.today,
      initialDate: _start,
    );
    if (d != null && mounted) setState(() => _start = d);
  }

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final colors = _palette(p);
    final isNew = widget.habit == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: heading(context, isNew ? '新建习惯' : '编辑习惯', size: 23),
            ),
            IconButton(
              tooltip: '取消',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(LucideIcons.x),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _title,
          autofocus: _title.text.isEmpty,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
          textInputAction: TextInputAction.done,
          maxLength: 40,
          decoration: const InputDecoration(
            hintText: '习惯名称，例如晨跑 15 分钟',
            counterText: '',
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Wrap(
            spacing: 6,
            children: [
              for (int i = 0; i < colors.length; i++)
                Semantics(
                  selected: _color == i,
                  child: IconButton(
                    onPressed: () => setState(() => _color = i),
                    tooltip: _colorNames[i],
                    icon: CircleAvatar(
                      backgroundColor: colors[i],
                      radius: 15,
                      child: _color == i
                          ? Icon(LucideIcons.check, color: p.onGreen, size: 20)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (isNew)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.calendarDays),
            title: const Text('开始日期'),
            subtitle: Text(
              same(_start, widget.today) ? '今天' : fullDate(_start),
            ),
            trailing: const Icon(LucideIcons.chevronRight),
            onTap: _pickStart,
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _title.text.trim().isEmpty ? null : _save,
          child: Text(isNew ? '创建习惯' : '保存'),
        ),
      ],
    );
  }
}

class HabitPage extends StatefulWidget {
  const HabitPage({super.key, required this.journal, required this.today});
  final Journal journal;
  final DateTime today;
  @override
  State<HabitPage> createState() => _HabitPageState();
}

class _HabitPageState extends State<HabitPage> {
  DateTime? _anchor;
  Journal get journal => widget.journal;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: journal,
    builder: (context, _) => _body(context),
  );

  Widget _body(BuildContext context) {
    final p = Paper.of(context);
    final habits = journal.habits.where((h) => !h.archived).toList();
    final today = dayOnly(widget.today);
    final done = habits.where((h) => h.checks.contains(dayKey(today))).length;
    final first = habits.fold(
      today,
      (a, h) => h.start.isBefore(a) ? h.start : a,
    );
    final anchor =
        _anchor == null || _anchor!.isBefore(first) || _anchor!.isAfter(today)
        ? today
        : _anchor!;
    final start = firstWeekday(anchor, journal.sunday);
    final days = List.generate(7, (i) => offsetDay(start, i));
    final thisWeek = !today.isAfter(days.last);
    void move(int delta) {
      if (delta < 0 && !first.isBefore(start) || delta > 0 && thisWeek) return;
      setState(
        () => _anchor = delta < 0 ? offsetDay(start, -1) : offsetDay(start, 7),
      );
    }

    final end = days.last;
    String shortDate(DateTime d) => '${d.month}.${digits(d.day)}';
    final range = start.year != today.year
        ? '${start.year}  ${shortDate(start)} – ${shortDate(end)}'
        : '${dateText(start)} – ${start.month == end.month ? '${end.day}日' : dateText(end)}';
    return SafeArea(
      bottom: false,
      child: GestureDetector(
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0).abs() > 180) {
            move(d.primaryVelocity! > 0 ? -1 : 1);
          }
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 12, 8),
                child: Row(
                  children: [
                    Expanded(child: heading(context, '习惯')),
                    IconButton(
                      tooltip: '已归档',
                      icon: const Icon(LucideIcons.archive),
                      onPressed: () => _archive(context, journal, today),
                    ),
                  ],
                ),
              ),
            ),
            if (habits.isEmpty)
              SliverToBoxAdapter(child: _EmptyHabits(journal, today))
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          '今日完成  $done / ${habits.length}',
                          style: TextStyle(color: p.sub, fontSize: 14),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 3,
                        child: LinearProgressIndicator(
                          value: done / habits.length,
                          backgroundColor: p.line,
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              PinnedHeaderSliver(
                child: ColoredBox(
                  color: p.bg,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _PeriodControls(
                            title: range,
                            previous: first.isBefore(start)
                                ? () => move(-1)
                                : null,
                            next: thisWeek ? null : () => move(1),
                            unit: '周',
                            reset: thisWeek
                                ? null
                                : () => setState(() => _anchor = null),
                          ),
                        ),
                        Row(
                          children: [
                            for (final d in days)
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      week[d.weekday - 1],
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: same(d, today) ? p.green : p.sub,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      width: 32,
                                      height: 32,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: same(d, today) ? p.green : null,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '${d.day}',
                                          style: display(
                                            17,
                                            same(d, today) ? p.onGreen : p.ink,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const Divider(),
                      ],
                    ),
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: habits.length,
                itemBuilder: (context, i) {
                  final habit = habits[i];
                  final color = _palette(p)[habit.color];
                  final times = days
                      .where((d) => habit.checks.contains(dayKey(d)))
                      .length;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          onTap: () =>
                              _details(context, journal, habit, today, anchor),
                          title: Text(
                            habit.title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$times 天',
                                style: TextStyle(color: p.sub, fontSize: 13),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                LucideIcons.chevronRight,
                                size: 16,
                                color: p.sub,
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            for (final d in days)
                              Expanded(
                                child: _DayMark(
                                  journal,
                                  habit,
                                  d,
                                  today,
                                  color,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                      ],
                    ),
                  );
                },
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    '点方格打卡，点习惯名称查看月历',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: p.sub),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyHabits extends StatelessWidget {
  const _EmptyHabits(this.journal, this.today);
  final Journal journal;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    const examples = [
      (LucideIcons.bookOpen, '阅读 20 分钟', 0),
      (LucideIcons.footprints, '散步 15 分钟', 1),
      (LucideIcons.moon, '睡前写日记', 3),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 30),
      child: Column(
        children: [
          ClipOval(
            child: Image.asset(
              'assets/art/${p.dark ? 'dusk' : 'meadow'}.png',
              width: 146,
              height: 146,
              alignment: const Alignment(.96, 0),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: 22),
          Text('从一件小事开始', style: song(23, p.ink)),
          const SizedBox(height: 8),
          Text('选一个习惯，记录每天的坚持。', style: TextStyle(color: p.sub)),
          const SizedBox(height: 24),
          for (final (icon, title, index) in examples) ...[
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                vertical: 4,
                horizontal: 6,
              ),
              leading: Icon(icon, color: _palette(p)[index]),
              title: Text(title),
              trailing: Icon(LucideIcons.plus, size: 20, color: p.sub),
              onTap: () => openHabitEditor(
                context,
                journal,
                initialTitle: title,
                initialColor: index,
                today: today,
              ),
            ),
            const Divider(),
          ],
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => openHabitEditor(context, journal, today: today),
              child: const Text('自定义习惯'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodControls extends StatelessWidget {
  const _PeriodControls({
    required this.title,
    required this.unit,
    required this.previous,
    required this.next,
    this.reset,
  });
  final String title, unit;
  final VoidCallback? previous, next, reset;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      if (reset != null) TextButton(onPressed: reset, child: Text('本$unit')),
      IconButton(
        onPressed: previous,
        tooltip: unit == '月' ? '上个月' : '上一周',
        icon: const Icon(LucideIcons.chevronLeft),
      ),
      IconButton(
        onPressed: next,
        tooltip: unit == '月' ? '下个月' : '下一周',
        icon: const Icon(LucideIcons.chevronRight),
      ),
    ],
  );
}

class _DayMark extends StatelessWidget {
  const _DayMark(
    this.journal,
    this.habit,
    this.date,
    this.today,
    this.color, {
    this.month = false,
  });
  final Journal journal;
  final Habit habit;
  final DateTime date, today;
  final Color color;
  final bool month;

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final checked = habit.checks.contains(dayKey(date));
    final valid = !date.isBefore(habit.start) && !date.isAfter(today);
    final current = same(date, today);
    final border = BorderRadius.circular(month ? 16 : 9);
    return Semantics(
      label: '${habit.title} ${fullDate(date)}',
      checked: checked,
      enabled: valid && !habit.archived,
      child: InkWell(
        borderRadius: border,
        onTap: !valid || habit.archived
            ? null
            : () {
                HapticFeedback.selectionClick();
                journal.toggleHabit(habit.id, date);
              },
        child: SizedBox(
          height: month ? 44 : 48,
          child: Center(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 170),
              width: month ? 32 : 30,
              height: month ? 32 : 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: border,
                color: checked
                    ? color
                    : !valid || month
                    ? Colors.transparent
                    : color.withValues(alpha: p.dark ? .12 : .08),
                border: current && !checked
                    ? Border.all(color: color, width: 1.5)
                    : null,
              ),
              child: month
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${date.day}',
                        style: TextStyle(
                          color: checked
                              ? p.onGreen
                              : valid
                              ? p.ink
                              : p.sub.withValues(alpha: .45),
                        ),
                      ),
                    )
                  : checked
                  ? Icon(LucideIcons.check, size: 18, color: p.onGreen)
                  : !valid
                  ? Container(width: 8, height: 2, color: p.line)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

void _archive(BuildContext context, Journal journal, DateTime today) {
  sheet<void>(
    context,
    (_) => ListenableBuilder(
      listenable: journal,
      builder: (ctx, _) {
        final archived = journal.habits.where((h) => h.archived);
        final p = Paper.of(ctx);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            heading(ctx, '已归档', size: 23),
            const SizedBox(height: 12),
            if (archived.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Text(
                  '归档后，习惯和打卡记录会保留在这里。',
                  style: TextStyle(color: p.sub),
                ),
              ),
            for (final habit in archived)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(habit.title),
                subtitle: Text('共打卡 ${habit.checks.length} 天'),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () => _details(ctx, journal, habit, today, today),
              ),
          ],
        );
      },
    ),
  );
}

// Until today's end, an unfinished day doesn't break yesterday's run.
int _streak(Habit habit, DateTime today) {
  int length = 0;
  DateTime d = habit.checks.contains(dayKey(today))
      ? today
      : offsetDay(today, -1);
  while (habit.checks.contains(dayKey(d))) {
    length++;
    d = offsetDay(d, -1);
  }
  return length;
}

void _details(
  BuildContext context,
  Journal journal,
  Habit habit,
  DateTime today,
  DateTime anchor,
) {
  final a = anchor.isBefore(habit.start) ? habit.start : anchor;
  var month = DateTime(a.year, a.month);
  sheet<void>(
    context,
    (_) => StatefulBuilder(
      builder: (ctx, update) => ListenableBuilder(
        listenable: journal,
        builder: (ctx, _) {
          final h = journal.habits.where((h) => h.id == habit.id).firstOrNull;
          if (h == null) return const SizedBox.shrink();
          final p = Paper.of(ctx);
          final color = _palette(p)[h.color];
          final prev = DateTime(month.year, month.month - 1);
          final next = DateTime(month.year, month.month + 1);
          final nDays = DateUtils.getDaysInMonth(month.year, month.month);
          final days = List.generate(nDays, (i) => offsetDay(month, i));
          final completed = days
              .where((d) => h.checks.contains(dayKey(d)))
              .length;
          final first = firstWeekday(month, journal.sunday);
          final blank = (month.weekday - first.weekday) % 7;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      h.title,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Wrap(
                spacing: 20,
                runSpacing: 6,
                children: [
                  Text('累计 ${h.checks.length} 天'),
                  if (!h.archived) Text('连续 ${_streak(h, today)} 天'),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(),
              _PeriodControls(
                title: '${month.year}年${month.month}月 · $completed 天',
                unit: '月',
                previous: month.isAfter(h.start)
                    ? () => update(() => month = prev)
                    : null,
                next: next.isAfter(today)
                    ? null
                    : () => update(() => month = next),
              ),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Center(
                        child: Text(
                          week[(first.weekday - 1 + i) % 7],
                          style: TextStyle(fontSize: 12, color: p.sub),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              for (int row = 0; row < blank + nDays; row += 7)
                Row(
                  children: [
                    for (int j = row - blank; j < row - blank + 7; j++)
                      Expanded(
                        child: j < 0 || j >= nDays
                            ? const SizedBox.shrink()
                            : _DayMark(
                                journal,
                                h,
                                days[j],
                                today,
                                color,
                                month: true,
                              ),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              const Divider(),
              Wrap(
                spacing: 8,
                children: [
                  if (!h.archived)
                    TextButton.icon(
                      icon: const Icon(LucideIcons.pencil, size: 17),
                      label: const Text('编辑'),
                      onPressed: () =>
                          openHabitEditor(ctx, journal, habit: h, today: today),
                    ),
                  TextButton.icon(
                    icon: Icon(
                      h.archived
                          ? LucideIcons.archiveRestore
                          : LucideIcons.archive,
                      size: 17,
                    ),
                    label: Text(h.archived ? '恢复' : '归档'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      journal.archiveHabit(h.id);
                    },
                  ),
                  TextButton.icon(
                    icon: const Icon(LucideIcons.trash2, size: 17),
                    label: const Text('删除'),
                    style: TextButton.styleFrom(foregroundColor: p.orange),
                    onPressed: () async {
                      final ok = await confirm(
                        ctx,
                        '删除习惯？',
                        '「${h.title}」和它的所有打卡记录将被删除。',
                        '删除',
                      );
                      if (!ctx.mounted || !ok) return;
                      Navigator.pop(ctx);
                      journal.removeHabit(h.id);
                    },
                  ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}

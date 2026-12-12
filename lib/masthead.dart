import 'dart:math' as math;

import 'model.dart';
import 'style.dart';

/// Painted as part of the date, not an image. Segment 1 starts at noon.
/// Each subsequent segment corresponds to the next civil day of that month.
class MonthSeal extends StatelessWidget {
  final DateTime month;
  final DateTime today;
  final Journal journal;
  final VoidCallback onTap;
  const MonthSeal({
    super.key,
    required this.month,
    required this.today,
    required this.journal,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final marks = <int>{
      for (var i = 1; i <= days; i++)
        if (journal.onDay(DateTime(month.year, month.month, i)).isNotEmpty) i,
    };
    final showToday = DateUtils.isSameMonth(month, today);
    return Semantics(
      label: '本月有记录 ${marks.length} 天，打开月历',
      button: true,
      child: Tooltip(
        message: '每一格代表一天，点亮的日期有记录',
        child: InkResponse(
          onTap: onTap,
          customBorder: const CircleBorder(),
          containedInkWell: true,
          child: ExcludeSemantics(
            child: CustomPaint(
              painter: _SealPainter(
                p,
                days,
                marks,
                showToday ? today.day : null,
              ),
              child: Center(
                child: FractionallySizedBox(
                  widthFactor: .46,
                  heightFactor: .44,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '已记',
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.25,
                            letterSpacing: 1.5,
                            color: p.sub,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${marks.length}',
                              style: display(21, p.ink, weight: 590),
                            ),
                            Text(
                              ' 天',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  final Paper p;
  final int days;
  final Set<int> marks;
  final int? today;
  const _SealPainter(this.p, this.days, this.marks, this.today);
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final style = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * .073;
    canvas.translate(size.width * .5, size.height * .5);
    for (int i = 1; i <= days; i++) {
      final has = marks.contains(i);
      final fifthMark = i % 5 == 0;
      style.color = has
          ? p.accent
          : p.dark
          ? const Color(0xff795761)
          : const Color(0xffe5c4b8);
      final len = i == today
          ? .98
          : has || fifthMark
          ? .92
          : .84;
      canvas.drawLine(Offset(0, -r * .658), Offset(0, -len * r), style);
      canvas.rotate(math.pi * 2 / days);
    }
  }

  @override
  bool shouldRepaint(_SealPainter old) =>
      old.days != days ||
      old.today != today ||
      old.p.dark != p.dark ||
      old.marks.length != marks.length ||
      !old.marks.containsAll(marks);
}

class Burst extends StatelessWidget {
  final double size;
  const Burst({super.key, this.size = 22});
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _BurstPainter(Paper.of(context).accent)),
  );
}

class _BurstPainter extends CustomPainter {
  final Color color;
  const _BurstPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * .22;
    canvas.translate(r, r);
    for (int n = 0; n < 12; n++) {
      canvas.drawLine(Offset(0, -r * .36), Offset(0, -r * .89), paint);
      canvas.rotate(math.pi / 6);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.color != color;
}

class Masthead extends StatelessWidget {
  final DateTime day, today;
  final VoidCallback onSearch, onSettings, onDate, onToday, onMonth;
  final Journal journal;
  const Masthead({
    super.key,
    required this.day,
    required this.today,
    required this.onSearch,
    required this.onSettings,
    required this.onDate,
    required this.onToday,
    required this.journal,
    required this.onMonth,
  });
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(21, 5, 21, 10),
      child: Column(
        children: [
          Row(
            children: [
              const Burst(size: 23),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Bullet Journal',
                      style: display(23, p.ink, weight: 630),
                    ),
                  ),
                ),
              ),
              if (!same(day, today))
                TextButton(
                  onPressed: onToday,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: const Text('今天'),
                ),
              IconButton(
                tooltip: '搜索',
                onPressed: onSearch,
                icon: const Icon(LucideIcons.search, size: 21),
              ),
              IconButton(
                tooltip: '设置',
                onPressed: onSettings,
                icon: const Icon(LucideIcons.settings2, size: 21),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Divider(color: p.ink, thickness: 1.35),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final height = (box.maxWidth * .31).clamp(86.0, 124.0);
              return SizedBox(
                height: height,
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: '选择日期，${fullDate(day)}，${weekday(day)}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onDate,
                          child: ExcludeSemantics(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                alignment: Alignment.centerLeft,
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      digits(day.day),
                                      style: display(
                                        92,
                                        p.accent,
                                        weight: 500,
                                      ).copyWith(height: 1, letterSpacing: -4),
                                    ),
                                    const SizedBox(width: 18),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          weekday(day),
                                          style: song(23, p.ink),
                                        ),
                                        const SizedBox(height: 5),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '${day.year}年${day.month}月',
                                              style: TextStyle(
                                                color: p.sub,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 3),
                                            Icon(
                                              LucideIcons.chevronDown,
                                              size: 15,
                                              color: p.sub,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    SizedBox.square(
                      dimension: height * .88,
                      child: MonthSeal(
                        month: day,
                        today: today,
                        journal: journal,
                        onTap: onMonth,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 9),
          const Divider(),
        ],
      ),
    );
  }
}

class WeekStrip extends StatelessWidget {
  final DateTime day, today;
  final Journal journal;
  final ValueChanged<DateTime> onDay;
  const WeekStrip({
    super.key,
    required this.day,
    required this.today,
    required this.journal,
    required this.onDay,
  });
  @override
  Widget build(BuildContext context) {
    final first = firstWeekday(day, journal.sunday);

    final p = Paper.of(context);
    return Semantics(
      label: '本周，左右滑动翻周',
      onIncrease: () => onDay(offsetDay(day, 7)),
      onDecrease: () => onDay(offsetDay(day, -7)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(11, 0, 11, 10),
        child: Row(
          children: [
            for (int i = 0; i < 7; i++)
              Expanded(
                child: Builder(
                  builder: (ctx) {
                    final d = offsetDay(first, i);
                    final active = same(d, day);
                    final now = same(d, today);
                    return Semantics(
                      button: true,
                      selected: active,
                      label:
                          '${fullDate(d)}，${weekday(d)}${journal.onDay(d).isNotEmpty ? '，有记录' : ''}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => onDay(d),
                        child: ExcludeSemantics(
                          child: Column(
                            children: [
                              Text(
                                week[d.weekday - 1],
                                style: TextStyle(
                                  color: active || now ? p.accent : p.sub,
                                  fontSize: 12.5,
                                  fontWeight: active || now
                                      ? FontWeight.w700
                                      : FontWeight.normal,
                                ),
                              ),
                              const SizedBox(height: 5),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: active
                                      ? p.accent
                                      : now
                                      ? p.soft
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Padding(
                                    padding: const EdgeInsets.all(3),
                                    child: Text(
                                      d.day.toString(),
                                      style: TextStyle(
                                        fontSize: 16,
                                        height: 1.25,
                                        fontWeight: active || now
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: active
                                            ? p.onAccent
                                            : now
                                            ? p.accent
                                            : p.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: journal.onDay(d).isNotEmpty
                                      ? (active ? p.accent : p.gold)
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

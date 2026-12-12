import 'style.dart';
import 'model.dart';

class Landscape extends StatelessWidget {
  final DateTime day, today;
  final VoidCallback onSearch, onSettings, onDate, onToday;
  const Landscape({
    super.key,
    required this.day,
    required this.today,
    required this.onSearch,
    required this.onSettings,
    required this.onDate,
    required this.onToday,
  });
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = (w / 2.098).clamp(152.0, 300.0);
        return ColoredBox(
          color: p.sky,
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.only(top: top + 46),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.white],
                    stops: [0, .15],
                  ).createShader(rect),
                  child: Image.asset(
                    'assets/art/${p.dark ? 'dusk' : 'meadow'}.png',
                    height: h,
                    width: w,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
              ),
              Positioned(
                top: top,
                left: 22,
                right: 10,
                height: 52,
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Bullet Journal',
                            style: display(24, p.ink, weight: 630),
                          ),
                        ),
                      ),
                    ),
                    if (!same(day, today))
                      TextButton(
                        onPressed: onToday,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('今天'),
                      ),
                    IconButton(
                      tooltip: '搜索',
                      onPressed: onSearch,
                      icon: const Icon(LucideIcons.search, size: 22),
                    ),
                    IconButton(
                      tooltip: '设置',
                      onPressed: onSettings,
                      icon: const Icon(LucideIcons.settings, size: 21),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 21,
                top: top + 51,
                height: h * .44,
                width: w * .58,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    button: true,
                    label: '选择日期，${fullDate(day)}，${weekday(day)}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onDate,
                      child: ExcludeSemantics(
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                digits(day.day),
                                style: display(
                                  70,
                                  p.ink,
                                  weight: 490,
                                ).copyWith(height: 1),
                              ),
                              const SizedBox(width: 13),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(weekday(day), style: song(20, p.ink)),
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${day.year}年${day.month}月',
                                        style: TextStyle(
                                          color: p.ink,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Icon(
                                        LucideIcons.chevronDown,
                                        size: 14,
                                        color: p.ink,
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
              Positioned(
                bottom: -.5,
                left: 0,
                right: 0,
                child: Container(
                  height: 19,
                  decoration: BoxDecoration(
                    color: p.bg,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(26),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
    final present = journal.entries.map((e) => e.day).toSet();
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
                          '${fullDate(d)}，${weekday(d)}${present.contains(d) ? '，有记录' : ''}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => onDay(d),
                        child: ExcludeSemantics(
                          child: Column(
                            children: [
                              Text(
                                week[d.weekday - 1],
                                style: TextStyle(
                                  color: active || now ? p.green : p.sub,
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
                                      ? p.green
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
                                            ? p.onGreen
                                            : now
                                            ? p.green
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
                                  color: present.contains(d)
                                      ? (active ? p.green : p.gold)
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

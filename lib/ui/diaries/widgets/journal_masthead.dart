import 'dart:async';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../widgets/expressive_image_frame.dart';
import '../../widgets/long_image/long_image_policy.dart';

/// 刊头、插画日签与本周选日。选日只决定新建记录的日期，不更改下方列表的范围。
class JournalMasthead extends StatefulWidget {
  const JournalMasthead({
    super.key,
    required this.onWrite,
    this.writeButtonKey,
  });

  final Key? writeButtonKey;

  final Future<void> Function(DateTime? day) onWrite;

  @override
  State<JournalMasthead> createState() => _JournalMastheadState();
}

class _JournalMastheadState extends State<JournalMasthead>
    with WidgetsBindingObserver {
  DateTime _today = DateUtils.dateOnly(DateTime.now());
  DateTime? _picked;
  Timer? _midnight;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  void _refresh() {
    final now = DateTime.now();
    if (!DateUtils.isSameDay(_today, now)) {
      _today = DateUtils.dateOnly(now);
      _picked = null;
    }
    _midnight?.cancel();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () => setState(_refresh),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_refresh);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    super.dispose();
  }

  Future<void> _write(DateTime date) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      // 普通当天新建保留实际时间；补记才需要显式日期。
      await widget.onWrite(DateUtils.isSameDay(date, _today) ? null : date);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? const Color(0xFFE9AA88) : const Color(0xFF94442F);
    final ink = dark ? const Color(0xFFA8D4C6) : const Color(0xFF193E3B);
    final first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final offset = (_today.weekday - first) % 7;
    final days = List.generate(
      7,
      (i) => DateTime(_today.year, _today.month, _today.day - offset + i),
    );
    final chosen = days.any((d) => DateUtils.isSameDay(d, _picked))
        ? _picked!
        : _today;
    final locale = Localizations.localeOf(context).toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PrintedCover(title: context.l10n.appTitle),
          ColoredBox(
            color: colors.surface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(3, 8, 3, 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(5, 0, 3, 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat.yMMMMd(locale).format(chosen),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                DateFormat.EEEE(locale).format(chosen),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          flex: 0,
                          child: FilledButton.icon(
                            key: widget.writeButtonKey,
                            onPressed: _opening ? null : () => _write(chosen),
                            style: FilledButton.styleFrom(
                              backgroundColor: dark
                                  ? const Color(0xFFA7CABB)
                                  : const Color(0xFF254944),
                              foregroundColor: dark
                                  ? const Color(0xFF142E2A)
                                  : const Color(0xFFFFF6DF),
                              minimumSize: const Size(0, 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            icon: const FaIcon(
                              FontAwesomeIcons.penNib,
                              size: 14,
                            ),
                            label: Text(context.l10n.journalWriteEntry),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 1,
                    thickness: .7,
                    color: colors.outlineVariant,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        for (final day in days)
                          Expanded(
                            child: _DayTab(
                              day: day,
                              chosen: DateUtils.isSameDay(day, chosen),
                              today: DateUtils.isSameDay(day, _today),
                              locale: locale,
                              accent: accent,
                              onTap: () => setState(() => _picked = day),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: .7, color: colors.outline),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 刊名保留在原画左上天空的留白里；大屏拆为书脊和图版以保留图的比例。
class _PrintedCover extends StatelessWidget {
  const _PrintedCover({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth > 560;
      final height = wide ? 235.0 : box.maxWidth * 9 / 16;
      final artWidth = wide ? height * 16 / 9 : box.maxWidth;
      final ratio = MediaQuery.devicePixelRatioOf(context);
      return Semantics(
        header: true,
        label: title,
        excludeSemantics: true,
        child: Container(
          height: height,
          decoration: const BoxDecoration(color: Color(0xFFF3DCAE)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Image(
                  fit: BoxFit.cover,
                  width: artWidth,
                  height: height,
                  image: boundedImageProvider(
                    const AssetImage('assets/art/journal_cover.webp'),
                    width: (artWidth * ratio).round(),
                    height: (height * ratio).round(),
                    cover: true,
                  ),
                  frameBuilder: expressiveImageFrameBuilder,
                ),
              ),
              PositionedDirectional(
                top: height * .055,
                start: box.maxWidth * (wide ? .035 : .044),
                width: wide ? box.maxWidth - artWidth + 45 : box.maxWidth * .47,
                height: height * .54,
                child: FittedBox(
                  alignment: AlignmentDirectional.topStart,
                  fit: BoxFit.contain,
                  child: Text(
                    title.replaceFirst(' ', '\n'),
                    style: const TextStyle(
                      fontFamily: 'InstrumentSerif',
                      fontSize: 59,
                      height: .88,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -1.8,
                      color: Color(0xFF153C38),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _DayTab extends StatelessWidget {
  const _DayTab({
    required this.day,
    required this.chosen,
    required this.today,
    required this.locale,
    required this.accent,
    required this.onTap,
  });
  final DateTime day;
  final bool chosen;
  final bool today;
  final String locale;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);
    final ink = chosen ? accent : theme.colorScheme.onSurface;
    final narrowDay = material.narrowWeekdays[day.weekday % 7];
    return Semantics(
      label: material.formatFullDate(day),
      button: true,
      selected: chosen,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(7),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: chosen ? accent.withValues(alpha: .13) : null,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  narrowDay,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: chosen ? accent : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  DateFormat('d', locale).format(day),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: ink,
                    fontWeight: chosen || today
                        ? FontWeight.w800
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

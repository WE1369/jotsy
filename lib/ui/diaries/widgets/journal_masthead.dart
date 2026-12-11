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
    final colors = Theme.of(context).colorScheme;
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DayHeading(
              date: chosen,
              locale: locale,
              writeButton: FilledButton.icon(
                key: widget.writeButtonKey,
                onPressed: _opening ? null : () => _write(chosen),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const FaIcon(FontAwesomeIcons.pen, size: 15),
                label: Text(context.l10n.journalWriteEntry),
              ),
            ),
            Divider(height: 1, thickness: .8, color: colors.outlineVariant),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  for (final day in days)
                    Expanded(
                      child: _DayTab(
                        day: day,
                        chosen: DateUtils.isSameDay(day, chosen),
                        today: DateUtils.isSameDay(day, _today),
                        onTap: () => setState(() => _picked = day),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 日期与写入入口排在同一张日历页，放大字号时让按钮自然换行。
class _DayHeading extends StatelessWidget {
  const _DayHeading({
    required this.date,
    required this.locale,
    required this.writeButton,
  });
  final DateTime date;
  final String locale;
  final Widget writeButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brand = Text(
      context.l10n.appTitle,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -.4,
        color: colors.onSurfaceVariant,
      ),
    );
    final dateHeading = Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat.MMMMd(locale).format(date),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontSize: 32,
              height: 1.14,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${DateFormat.y(locale).format(date)} · ${DateFormat.EEEE(locale).format(date)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 12, 10),
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          if (box.maxWidth / scale < 276) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                brand,
                const SizedBox(height: 6),
                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  spacing: 10,
                  overflowSpacing: 6,
                  children: [dateHeading, writeButton],
                ),
              ],
            );
          }
          final ratio = MediaQuery.devicePixelRatioOf(context);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [brand, const SizedBox(height: 10), dateHeading],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                flex: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image(
                        width: 96,
                        height: 64,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                        color: theme.brightness == Brightness.dark
                            ? colors.onSurfaceVariant
                            : null,
                        colorBlendMode: BlendMode.multiply,
                        image: boundedImageProvider(
                          const AssetImage('assets/art/journal_city.webp'),
                          width: (96 * ratio).round(),
                          height: (64 * ratio).round(),
                        ),
                        frameBuilder: expressiveImageFrameBuilder,
                      ),
                    ),
                    const SizedBox(height: 4),
                    writeButton,
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DayTab extends StatelessWidget {
  const _DayTab({
    required this.day,
    required this.chosen,
    required this.today,
    required this.onTap,
  });
  final DateTime day;
  final bool chosen;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final material = MaterialLocalizations.of(context);
    return Semantics(
      label: material.formatFullDate(day),
      button: true,
      selected: chosen,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                material.narrowWeekdays[day.weekday % 7],
                style: theme.textTheme.labelSmall?.copyWith(
                  color: chosen ? colors.primary : colors.onSurfaceVariant,
                  fontWeight: chosen ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Container(
                constraints: const BoxConstraints(minWidth: 29, minHeight: 29),
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                decoration: BoxDecoration(
                  color: chosen ? colors.primaryContainer : null,
                  border: chosen || today
                      ? Border.all(
                          color: colors.primary,
                          width: chosen ? 1.4 : 1,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    material.formatDecimal(day.day),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: chosen
                          ? colors.onPrimaryContainer
                          : colors.onSurface,
                      fontWeight: chosen || today
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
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

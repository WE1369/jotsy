import 'dart:async';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';

/// 选中本周的日期可直接补记，保留下方时间轴完整的浏览范围。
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
    final text = Theme.of(context).textTheme;
    final isToday = DateUtils.isSameDay(chosen, _today);
    return Material(
      color: colors.primaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 9, 16, 18),
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              overflowSpacing: 10,
              children: [
                Semantics(
                  header: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat.MMMMd(locale).format(chosen),
                        style: text.headlineMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                          letterSpacing: -.7,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        [
                          if (isToday) context.l10n.calendarRelativeToday,
                          DateFormat.EEEE(locale).format(chosen),
                        ].join(' · '),
                        style: text.bodyMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  key: widget.writeButtonKey,
                  onPressed: _opening ? null : () => _write(chosen),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 17),
                    shape: const StadiumBorder(),
                  ),
                  icon: const FaIcon(FontAwesomeIcons.plus, size: 16),
                  label: Text(context.l10n.journalWriteEntry),
                ),
              ],
            ),
          ),
          Material(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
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
          ),
        ],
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
                style: theme.textTheme.labelMedium?.copyWith(
                  color: chosen ? colors.primary : colors.onSurfaceVariant,
                  fontWeight: chosen ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                decoration: BoxDecoration(
                  color: chosen ? colors.primary : null,
                  border: !chosen && today
                      ? Border.all(color: colors.primary, width: 1.2)
                      : null,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    material.formatDecimal(day.day),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: chosen ? colors.onPrimary : colors.onSurface,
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

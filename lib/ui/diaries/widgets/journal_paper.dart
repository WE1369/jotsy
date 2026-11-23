import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_surface/widgets/app_page_backdrop.dart';

/// 点阵只画在默认纸面上。用户选用照片或底色时，仍按原有设置显示。
class JournalPaper extends StatelessWidget {
  const JournalPaper({super.key, this.color, this.child});

  final Color? color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!AppPageBackdrop.of(context).wantsBackground)
            RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _DotGrid(
                    Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.19),
                  ),
                ),
              ),
            ),
          ?child,
        ],
      ),
    );
  }
}

class _DotGrid extends CustomPainter {
  const _DotGrid(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()..color = color;
    for (double y = 9; y < size.height; y += 18) {
      for (double x = 9; x < size.width; x += 18) {
        canvas.drawCircle(Offset(x, y), 0.72, pen);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid oldDelegate) => color != oldDelegate.color;
}

class JournalMasthead extends StatefulWidget {
  const JournalMasthead({super.key});

  @override
  State<JournalMasthead> createState() => _JournalMastheadState();
}

class _JournalMastheadState extends State<JournalMasthead>
    with WidgetsBindingObserver {
  late DateTime _today;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshDay();
  }

  void _refreshDay() {
    final now = DateTime.now();
    _today = now;
    _timer?.cancel();
    _timer = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () => setState(_refreshDay),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_refreshDay);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final ink = AppPageBackdrop.onBackgroundTextStyle(
      context,
      theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface),
    );
    final rule = BorderSide(
      color: (ink?.color ?? theme.colorScheme.outline).withValues(alpha: 0.48),
      width: 0.7,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              context.l10n.appTitle,
              style: AppPageBackdrop.onBackgroundTextStyle(
                context,
                theme.textTheme.displaySmall?.copyWith(
                  fontFamily: 'InstrumentSerif',
                  fontSize: 54,
                  height: 1.07,
                  letterSpacing: -1.3,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: rule, bottom: rule),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 10,
                children: [
                  Text(DateFormat.yMMMd(locale).format(_today), style: ink),
                  Text(DateFormat.EEEE(locale).format(_today), style: ink),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

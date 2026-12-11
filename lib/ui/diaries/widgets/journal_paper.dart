import 'package:flutter/material.dart';

import '../../app_surface/widgets/app_page_backdrop.dart';

export 'journal_masthead.dart';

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
                    ).colorScheme.onSurfaceVariant.withValues(alpha: 0.16),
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
    for (double y = 11; y < size.height; y += 22) {
      for (double x = 11; x < size.width; x += 22) {
        canvas.drawCircle(Offset(x, y), 0.64, pen);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid oldDelegate) => color != oldDelegate.color;
}

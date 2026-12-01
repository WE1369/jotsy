import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';

/// The rule fills in as the reader checks off written tasks in this entry.
class JournalChecklistLine extends StatelessWidget {
  const JournalChecklistLine({
    super.key,
    required this.done,
    required this.total,
    required this.ink,
    required this.style,
  });

  final int done;
  final int total;
  final Color ink;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = l10n.todoStepsProgress(done, total);
    return Row(
      children: [
        Flexible(child: Text(l10n.bulletLegendTasks, style: style)),
        const SizedBox(width: 8),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(color: ink.withValues(alpha: .2)),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: done / total,
                child: ColoredBox(color: ink, child: const SizedBox(height: 2)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(status, style: style)),
      ],
    );
  }
}

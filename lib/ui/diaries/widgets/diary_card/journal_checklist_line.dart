import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../l10n/app_localizations.dart';

/// The rule fills in as the reader checks off written tasks in this entry.
class JournalChecklistLine extends StatelessWidget {
  const JournalChecklistLine({
    super.key,
    required this.done,
    required this.total,
    required this.ink,
    required this.style,
    this.compact = false,
  });

  final int done;
  final int total;
  final Color ink;
  final TextStyle? style;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = l10n.todoStepsProgress(done, total);
    if (compact) {
      return Semantics(
        label: '${l10n.bulletLegendTasks} $status',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(FontAwesomeIcons.squareCheck, size: 13, color: ink),
            const SizedBox(width: 5),
            Flexible(
              child: Text(status, style: style?.copyWith(color: ink)),
            ),
          ],
        ),
      );
    }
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

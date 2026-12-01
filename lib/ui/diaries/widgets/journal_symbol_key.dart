import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_surface/widgets/app_page_backdrop.dart';
import 'journal_entries_heading.dart';

/// A blank journal's notation key. Each column pairs a printed mark with its
/// meaning. The key wraps to one column when a phone uses very large type.
class JournalSymbolKey extends StatelessWidget {
  const JournalSymbolKey({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final entries = [
      (FontAwesomeIcons.square, l10n.bulletLegendTasks, scheme.tertiary),
      (FontAwesomeIcons.circle, l10n.bulletLegendEvents, scheme.secondary),
      (FontAwesomeIcons.minus, l10n.bulletLegendNotes, scheme.primary),
    ];
    final rule = BorderSide(color: scheme.outlineVariant, width: .7);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 3, 8, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          JournalSectionHeading(label: l10n.journalSymbolKey),
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              border: Border.fromBorderSide(rule),
              borderRadius: const BorderRadius.all(Radius.circular(4)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked =
                    constraints.maxWidth <
                    MediaQuery.textScalerOf(context).scale(13) * 18;
                final cells = <Widget>[];
                for (var i = 0; i < entries.length; i++) {
                  final (icon, label, pigment) = entries[i];
                  final mark = ExcludeSemantics(
                    child: Container(
                      width: 36,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: pigment.withValues(alpha: .12),
                        borderRadius: const BorderRadiusDirectional.only(
                          topStart: Radius.circular(7),
                          topEnd: Radius.circular(3),
                          bottomStart: Radius.circular(3),
                          bottomEnd: Radius.circular(8),
                        ),
                      ),
                      child: FaIcon(icon, size: 16, color: pigment),
                    ),
                  );
                  final meaning = Text(
                    label,
                    textAlign: stacked ? TextAlign.start : TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  );
                  final cell = Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: stacked ? 8 : 13,
                    ),
                    decoration: i == 0
                        ? null
                        : BoxDecoration(
                            border: stacked
                                ? Border(top: rule)
                                : BorderDirectional(start: rule),
                          ),
                    child: stacked
                        ? Row(
                            children: [
                              mark,
                              const SizedBox(width: 12),
                              Expanded(child: meaning),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              mark,
                              const SizedBox(height: 6),
                              meaning,
                            ],
                          ),
                  );
                  cells.add(stacked ? cell : Expanded(child: cell));
                }
                return stacked
                    ? Column(children: cells)
                    : IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: cells,
                        ),
                      );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.autoT0154,
            style: AppPageBackdrop.onBackgroundTextStyle(
              context,
              theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
      (FontAwesomeIcons.square, l10n.bulletLegendTasks),
      (FontAwesomeIcons.circle, l10n.bulletLegendEvents),
      (FontAwesomeIcons.minus, l10n.bulletLegendNotes),
    ];
    final labelStyle = AppPageBackdrop.onBackgroundTextStyle(
      context,
      theme.textTheme.bodyMedium?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
    );
    final iconStyle = AppPageBackdrop.onBackgroundTextStyle(
      context,
      TextStyle(color: scheme.primary),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 4, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          JournalSectionHeading(label: l10n.journalSymbolKey),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  constraints.maxWidth <
                  MediaQuery.textScalerOf(context).scale(14) * 18;
              final cells = [
                for (final (icon, label) in entries)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: FaIcon(
                          icon,
                          size: 16,
                          color: iconStyle?.color,
                          shadows: iconStyle?.shadows,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(child: Text(label, style: labelStyle)),
                    ],
                  ),
              ];
              return stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: cells,
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        for (final cell in cells) Expanded(child: cell),
                      ],
                    );
            },
          ),
          const SizedBox(height: 12),
          Text(
            l10n.autoT0154,
            style: AppPageBackdrop.onBackgroundTextStyle(
              context,
              theme.textTheme.bodyMedium?.copyWith(
                fontSize: 15,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../widgets/image_viewer_hero.dart';
import 'diary_card_cover.dart';

/// Dates, covers, and pin marks live in the margin of the page index. The
/// caller supplies the usual DiaryCard content and its interaction surface.
class JournalIndexRow extends StatelessWidget {
  const JournalIndexRow({
    super.key,
    required this.date,
    required this.diaryId,
    required this.blocks,
    this.cover,
    this.coverAnchor,
    this.pin,
  });

  final DateTime date;
  final String diaryId;
  final Widget blocks;
  final String? cover;
  final ImageViewerHeroAnchor? coverAnchor;
  final Widget? pin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final local = date.toLocal();
    final month = local.year == DateTime.now().year
        ? DateFormat.MMM(locale).format(local)
        : DateFormat.yMMM(locale).format(local);
    final material = MaterialLocalizations.of(context);
    final railWidth = MediaQuery.textScalerOf(
      context,
    ).scale(52).clamp(52.0, 82.0);
    final hairline = scheme.outline.withValues(alpha: .42);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: hairline, width: .7)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(2, 7, 2, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: railWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Semantics(
                    label: material.formatFullDate(local),
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Text(
                          month,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            letterSpacing: .25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            material.formatDecimal(local.day),
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontFamily: 'InstrumentSerif',
                              fontFamilyFallback: const ['HarmonyOSSansSC'],
                              fontSize: 38,
                              height: 1,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (cover case final source?)
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: DiaryCardCoverHero(
                        diaryId: diaryId,
                        anchor: coverAnchor,
                        borderRadius: BorderRadius.circular(3),
                        child: DiaryCardCoverImage(
                          source: source,
                          width: 42,
                          height: 42,
                          radius: 3,
                        ),
                      ),
                    ),
                  if (pin case final badge?)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: badge,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(color: scheme.outlineVariant, width: .7),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14),
                  child: blocks,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

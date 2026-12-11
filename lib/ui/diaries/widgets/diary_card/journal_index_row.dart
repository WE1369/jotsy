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
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final monthStyle = theme.textTheme.bodyMedium?.copyWith(
      fontSize: 14,
      height: 1.3,
      color: scheme.onSurfaceVariant,
    );
    final dayStyle = theme.textTheme.headlineSmall?.copyWith(
      fontSize: 28,
      height: 1.08,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: DateUtils.isSameDay(local, DateTime.now())
          ? scheme.primary
          : scheme.onSurface,
    );
    final thumbnail = cover == null
        ? null
        : DiaryCardCoverHero(
            diaryId: diaryId,
            anchor: coverAnchor,
            borderRadius: BorderRadius.circular(6),
            child: DiaryCardCoverImage(
              source: cover!,
              width: 40,
              height: 40,
              radius: 6,
            ),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: scheme.outlineVariant, width: .7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(2, 9, 2, 12),
        child: LayoutBuilder(
          builder: (context, box) {
            final stacked = box.maxWidth / scale < 235;
            final dateLabel = Semantics(
              label: material.formatFullDate(local),
              excludeSemantics: true,
              child: stacked
                  ? Text(
                      DateFormat.yMMMd(locale).format(local),
                      style: monthStyle,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          material.formatDecimal(local.day),
                          style: dayStyle,
                        ),
                        Text(month, style: monthStyle),
                      ],
                    ),
            );
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [dateLabel, ?pin, ?thumbnail],
                  ),
                  const SizedBox(height: 6),
                  blocks,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: (54 * scale).clamp(54.0, 86.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      dateLabel,
                      if (pin != null) ...[const SizedBox(height: 5), pin!],
                      if (thumbnail != null) ...[
                        const SizedBox(height: 6),
                        thumbnail,
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: blocks),
              ],
            );
          },
        ),
      ),
    );
  }
}

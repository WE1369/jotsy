import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../widgets/image_viewer_hero.dart';
import 'diary_card_cover.dart';

/// 月标题属于本月第一篇记录，不额外占用快速滚动条的篇数索引。
class JournalMonthHeading extends StatelessWidget {
  const JournalMonthHeading({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 14, 4, 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          header: true,
          child: Text(
            DateFormat.yMMMM(locale).format(date.toLocal()),
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// 日期按本地时间排列。按标题、更新时间排序时，每条日期独立显示月份。
class JournalIndexRow extends StatelessWidget {
  const JournalIndexRow({
    super.key,
    required this.date,
    required this.diaryId,
    required this.blocks,
    this.groupedByMonth = false,
    this.cover,
    this.coverAnchor,
    this.pin,
  });

  final DateTime date;
  final String diaryId;
  final Widget blocks;
  final bool groupedByMonth;
  final String? cover;
  final ImageViewerHeroAnchor? coverAnchor;
  final Widget? pin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final local = date.toLocal();
    final now = DateTime.now();
    final today = DateUtils.isSameDay(local, now);
    final material = MaterialLocalizations.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final labelStyle = theme.textTheme.labelMedium?.copyWith(
      fontSize: 12,
      height: 1.25,
      fontWeight: FontWeight.w500,
      color: today ? colors.onPrimaryContainer : colors.onSurfaceVariant,
    );
    final dayStyle = theme.textTheme.titleLarge?.copyWith(
      fontSize: 21,
      height: 1.15,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: today ? colors.onPrimaryContainer : colors.onSurface,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 0),
      child: LayoutBuilder(
        builder: (context, box) {
          final stacked = box.maxWidth / scale < (cover == null ? 220 : 260);
          final side = stacked ? 48.0 : (box.maxWidth * .21).clamp(56.0, 86.0);
          final thumbnail = cover == null
              ? null
              : DiaryCardCoverHero(
                  diaryId: diaryId,
                  anchor: coverAnchor,
                  borderRadius: BorderRadius.circular(9),
                  child: DiaryCardCoverImage(
                    source: cover!,
                    width: side,
                    height: side,
                    radius: 9,
                  ),
                );
          final stamp = Semantics(
            label: material.formatFullDate(local),
            excludeSemantics: true,
            child: stacked
                ? Text(
                    DateFormat.yMMMEd(locale).format(local),
                    style: labelStyle,
                  )
                : Container(
                    width: (48 * scale).clamp(44.0, 76.0),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: today
                          ? colors.primaryContainer
                          : colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Column(
                      children: [
                        if (!groupedByMonth && local.year != now.year)
                          Text(
                            DateFormat.y(locale).format(local),
                            style: labelStyle,
                          ),
                        Text(
                          groupedByMonth
                              ? DateFormat.E(locale).format(local)
                              : DateFormat.MMM(locale).format(local),
                          style: labelStyle,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 1),
                        Text(
                          material.formatDecimal(local.day),
                          style: dayStyle,
                        ),
                      ],
                    ),
                  ),
          );
          final body = DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: .68),
                  width: .7,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: blocks),
                  if (thumbnail != null && !stacked) ...[
                    const SizedBox(width: 12),
                    thumbnail,
                  ],
                ],
              ),
            ),
          );
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [stamp, ?pin, ?thumbnail],
                ),
                body,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Column(
                  children: [
                    stamp,
                    if (pin != null) ...[const SizedBox(height: 5), pin!],
                  ],
                ),
              ),
              const SizedBox(width: 13),
              Expanded(child: body),
            ],
          );
        },
      ),
    );
  }
}

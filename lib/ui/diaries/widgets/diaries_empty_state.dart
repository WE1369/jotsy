import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:node_diary/l10n/app_localizations.dart';

import '../../../app/theme/app_spacing.dart';
import '../../app_surface/widgets/app_page_backdrop.dart';
import 'journal_symbol_key.dart';

/// 空白手帐展示速记符号；没有搜索结果时给出调整关键词的提示。
///
class DiariesEmptyState extends StatelessWidget {
  const DiariesEmptyState({super.key, this.isSearchResultEmpty = false});

  /// 搜索没有结果：换成放大镜与“换个关键词”的提示。
  final bool isSearchResultEmpty;

  static const double _iconDiscSize = 72;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // 有背景图时图标与文字经同一可读性兜底（无背景图时原样返回）。
    TextStyle? onBackground(TextStyle? style) =>
        AppPageBackdrop.onBackgroundTextStyle(context, style);
    final iconStyle = onBackground(TextStyle(color: scheme.primary));
    if (!isSearchResultEmpty) return const JournalSymbolKey();

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xl * 2,
        bottom: AppSpacing.l,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: _iconDiscSize,
            height: _iconDiscSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primary.withValues(alpha: 0.10),
            ),
            child: FaIcon(
              FontAwesomeIcons.magnifyingGlass,
              size: 28,
              color: iconStyle?.color,
              shadows: iconStyle?.shadows,
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          Text(
            l10n.autoT0152,
            textAlign: TextAlign.center,
            style: onBackground(
              theme.textTheme.titleMedium?.copyWith(color: scheme.onSurface),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.autoT0153,
            textAlign: TextAlign.center,
            style: onBackground(
              theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

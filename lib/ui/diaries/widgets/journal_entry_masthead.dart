import 'package:flutter/material.dart';

import '../../app_surface/widgets/app_page_backdrop.dart';
import '../../widgets/keyboard_visibility.dart';

/// 页眉与正文共用版心。软键盘展开时仅调整间距，保留原生标题输入框与选区。
class JournalEntryMasthead extends StatelessWidget {
  const JournalEntryMasthead({
    super.key,
    required this.label,
    required this.titleField,
  });

  final String label;
  final Widget titleField;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final compact = KeyboardVisibility.of(context);
    final labelStyle = AppPageBackdrop.onBackgroundTextStyle(
      context,
      theme.textTheme.labelLarge?.copyWith(
        color: colors.primary,
        letterSpacing: .3,
        fontWeight: FontWeight.w600,
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: compact ? 2 : 10, bottom: compact ? 3 : 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 3,
                height: 14,
                child: ColoredBox(color: colors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: labelStyle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          titleField,
          Divider(height: 1, thickness: .7, color: colors.outlineVariant),
        ],
      ),
    );
  }
}

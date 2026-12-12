import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_surface/widgets/app_page_backdrop.dart';

/// 将默认日志标题中的星期降一级显示。所有字符仍属于同一个可编辑字符串。
class JournalTitleController extends TextEditingController {
  String _generatedTitle = '';
  TextRange _date = TextRange.empty;

  void configureDate(DateTime day, AppLocalizations l10n) {
    final locale = l10n.localeName;
    final date = DateFormat.yMMMMd(locale).format(day);
    final weekday = DateFormat.EEEE(locale).format(day);
    _generatedTitle = l10n.diaryTemplateDailyTitle(date, weekday);
    final start = _generatedTitle.indexOf(date);
    _date = TextRange(start: start, end: start + date.length);
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (style == null ||
        !_date.isValid ||
        text != _generatedTitle ||
        (withComposing &&
            value.isComposingRangeValid &&
            !value.composing.isCollapsed)) {
      // 中文输入法组合下划线和用户自拟标题仍由 TextEditingController 原样绘制。
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    // 日期是模板生成的起始标题。自拟标题始终使用正文编辑器的完整标题字阶。
    final dateStyle = style.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 1.25,
    );
    final secondary = AppPageBackdrop.onBackgroundTextStyle(
      context,
      style.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
      ),
    );
    return TextSpan(
      style: style,
      children: [
        if (_date.start > 0)
          TextSpan(text: _date.textBefore(text), style: secondary),
        TextSpan(text: _date.textInside(text), style: dateStyle),
        if (_date.end < text.length)
          TextSpan(text: _date.textAfter(text), style: secondary),
      ],
    );
  }
}

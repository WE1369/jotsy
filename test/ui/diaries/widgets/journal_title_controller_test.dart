import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:node_diary/l10n/app_localizations.dart';
import 'package:node_diary/ui/diaries/widgets/journal_title_controller.dart';

void main() {
  testWidgets(
    'weekday styling never changes the title text or active IME range',
    (tester) async {
      await initializeDateFormatting();
      final controller = JournalTitleController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      final context = tester.element(find.byType(SizedBox).last);
      const base = TextStyle(fontSize: 26);
      final day = DateTime(2026, 12, 10);
      for (final locale in ['zh', 'en', 'ja', 'ru']) {
        final date = DateFormat.yMMMMd(locale).format(day);
        final weekday = DateFormat.EEEE(locale).format(day);
        final l10n = lookupAppLocalizations(Locale(locale));
        controller.configureDate(day, l10n);
        controller.text = l10n.diaryTemplateDailyTitle(date, weekday);
        final span = controller.buildTextSpan(
          context: context,
          style: base,
          withComposing: true,
        );
        expect(span.toPlainText(), controller.text);
        expect(
          span.children!
              .whereType<TextSpan>()
              .firstWhere((part) => part.text!.contains(weekday))
              .style!
              .fontSize,
          lessThan(26),
        );
      }
      controller.value = const TextEditingValue(
        text: '打字',
        composing: TextRange(start: 0, end: 2),
      );
      final typing = controller.buildTextSpan(
        context: context,
        style: base,
        withComposing: true,
      );
      expect(typing.toPlainText(), '打字');
      expect(
        (typing.children![1] as TextSpan).style!.decoration,
        TextDecoration.underline,
      );
    },
  );
}

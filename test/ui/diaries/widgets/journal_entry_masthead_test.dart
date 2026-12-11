import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:node_diary/l10n/app_localizations.dart';
import 'package:node_diary/ui/app_surface/widgets/app_page_backdrop.dart';
import 'package:node_diary/ui/diaries/widgets/journal_entry_masthead.dart';
import 'package:node_diary/ui/diaries/widgets/journal_title_controller.dart';

void main() {
  testWidgets(
    'the editable title keeps its width and selection when the keyboard opens',
    (tester) async {
      final theme = ThemeData(brightness: Brightness.dark);
      final controller = TextEditingController(text: '春日散步');
      addTearDown(controller.dispose);
      Future<void> show(double keyboard, double scale, bool ownPaper) =>
          tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: MediaQuery(
                  data: MediaQueryData(
                    viewInsets: EdgeInsets.only(bottom: keyboard),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 320,
                      child: AppPageBackdropScope(
                        backdrop: AppPageBackdrop.plain(
                          theme.colorScheme,
                          wantsBackground: ownPaper,
                        ),
                        child: JournalEntryMasthead(
                          label: '每日速记',
                          titleField: TextField(controller: controller),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
      final header = find.byType(JournalEntryMasthead);
      final title = find.byType(TextField);
      await show(0, 1.35, false);
      final initialHeight = tester.getSize(header).height;
      await tester.tap(title);
      await tester.pump();
      controller.selection = const TextSelection(
        baseOffset: 1,
        extentOffset: 3,
      );
      await show(280, 1.35, true);
      expect(tester.getSize(header).height, lessThan(initialHeight));
      expect(tester.getSize(title).width, 320);
      expect(
        controller.selection,
        const TextSelection(baseOffset: 1, extentOffset: 3),
      );
      expect(find.text('春日散步'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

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

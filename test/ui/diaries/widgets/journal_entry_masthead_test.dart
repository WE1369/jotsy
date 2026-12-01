import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:node_diary/ui/app_surface/widgets/app_page_backdrop.dart';
import 'package:node_diary/ui/diaries/widgets/journal_entry_masthead.dart';

void main() {
  testWidgets('large text and custom paper leave the full title editable', (
    tester,
  ) async {
    final theme = ThemeData(brightness: Brightness.dark);
    Future<void> show({required double scale, required bool ownPaper}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: Center(
                  child: SizedBox(
                    width: 350,
                    child: AppPageBackdropScope(
                      backdrop: AppPageBackdrop.plain(
                        theme.colorScheme,
                        wantsBackground: ownPaper,
                      ),
                      child: const JournalEntryMasthead(
                        label: '每日速记',
                        titleField: TextField(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

    final title = find.byType(TextField);
    final art = find.descendant(
      of: find.byType(JournalEntryMasthead),
      matching: find.byType(Image),
    );
    await show(scale: 1, ownPaper: false);
    final small = tester.getRect(title);
    expect(small.right, lessThan(tester.getTopLeft(art).dx));
    await tester.enterText(title, '春日散步');

    await show(scale: 1.8, ownPaper: false);
    expect(tester.getSize(title).width, 350);
    expect(
      tester.getTopLeft(title).dy,
      greaterThan(tester.getBottomLeft(art).dy),
    );

    await show(scale: 1, ownPaper: true);
    expect(art, findsNothing);
    expect(tester.getSize(title).width, 350);
    expect(find.text('春日散步'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

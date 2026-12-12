import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:node_diary/core/services/day_photo_library.dart';
import 'package:node_diary/ui/diaries/pages/diaries_page.dart';
import 'package:node_diary/ui/diaries/pages/edit_diary_page.dart';
import 'package:node_diary/ui/diaries/widgets/journal_masthead.dart';

import '../../../support/diary_content_test_helpers.dart';
import '../../../support/diary_drafts_harness.dart';
import '../../../support/fake_day_photo_library.dart';

void main() {
  testWidgets('the corner create action takes over as the cover scrolls away', (
    tester,
  ) async {
    final h = await DiaryDraftsHarness.create(tester);
    await tester.runAsync(() async {
      for (var i = 0; i < 12; i++) {
        await h.database.createDiary(
          title: 'Entry $i',
          contentDocJson: plainTextToContentJson('Entry body'),
          contentText: 'Entry body',
          metadataJson: '{}',
          tagIds: [],
        );
      }
    });
    final visibility = <bool>[];
    await h.pump(DiariesPage(onFabVisibilityChanged: visibility.add));
    await h.settle();
    expect(visibility.last, isFalse);

    final position = Scrollable.of(
      tester.element(find.byType(JournalMasthead)),
    ).position;
    expect(
      position.maxScrollExtent,
      greaterThan(tester.getSize(find.byType(JournalMasthead)).height),
    );
    position.jumpTo(position.maxScrollExtent);
    await h.settle();
    expect(visibility.last, isTrue);

    position.jumpTo(0);
    await h.settle();
    expect(visibility.last, isFalse);
    await h.unmount();
  });

  for (final returnToToday in [false, true]) {
    testWidgets(
      returnToToday
          ? 'returning to today writes at the current time'
          : 'selecting another weekday opens its dated daily entry',
      (tester) async {
        final h = await DiaryDraftsHarness.create(tester);
        await h.pump(
          const DiariesPage(),
          overrides: [
            dayPhotoLibraryProvider.overrideWithValue(
              FakeDayPhotoLibrary(access: DayPhotoAccess.denied),
            ),
          ],
        );
        await h.settle();
        final cover = find.byType(JournalMasthead);
        final material = MaterialLocalizations.of(tester.element(cover));
        final now = DateTime.now();
        // Stay inside the displayed week, including on its first day.
        final other = DateTime(
          now.year,
          now.month,
          now.day + (now.weekday % 7 == material.firstDayOfWeekIndex ? 1 : -1),
        );
        Future<void> select(DateTime date) async {
          final day = find.descendant(
            of: cover,
            matching: find.bySemanticsLabel(material.formatFullDate(date)),
          );
          await tester.tap(day);
          await tester.pump();
        }

        await select(other);
        if (returnToToday) await select(now);
        await tester.tap(find.text(h.l10n.journalWriteEntry));
        await h.settle();
        await tester.pump(const Duration(seconds: 1));
        await h.settle();
        final editor = find.byType(EditDiaryPage);
        expect(
          tester.widget<EditDiaryPage>(editor).createDateOverride,
          returnToToday ? isNull : equals(other),
        );
        final expected = returnToToday ? now : other;
        final title = tester.widget<TextField>(
          find.descendant(of: editor, matching: find.byType(TextField)).first,
        );
        expect(
          title.controller!.text,
          '${DateFormat.yMMMMd('zh').format(expected)} ${DateFormat.EEEE('zh').format(expected)}',
        );
        await h.unmount();
      },
    );
  }
}

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folia/daily.dart';
import 'package:folia/model.dart';
import 'package:folia/style.dart';

Future<void> _open(WidgetTester tester, Journal journal, DateTime today) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final date = ValueNotifier(today);
  addTearDown(date.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: const Paper(false).theme(),
      locale: const Locale('zh'),
      supportedLocales: const [Locale('zh')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: ListenableBuilder(
          listenable: Listenable.merge([date, journal]),
          builder: (_, _) => Daily(
            journal: journal,
            today: today,
            day: date.value,
            go: (day) => date.value = day,
            search: () {},
            review: () {},
            showMonth: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await _tap(tester, find.text('保存'));
}

void main() {
  late Journal journal;
  late DateTime today;
  setUp(() {
    journal = Journal();
    today = dayOnly(DateTime.now());
  });

  testWidgets('a first task can be checked and reopened from the day page', (
    tester,
  ) async {
    await _open(tester, journal, today);
    await _tap(tester, find.text('任务'));
    await _save(tester, '给绿萝浇水');
    expect(find.text('给绿萝浇水'), findsOneWidget);
    expect(find.text('0 / 1'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('完成任务'));
    expect(journal.onDay(today).single.done, isTrue);
    expect(find.text('1 / 1'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('标为未完成'));
    expect(journal.onDay(today).single.done, isFalse);
    expect(find.text('0 / 1'), findsOneWidget);
  });

  testWidgets('a starred note stays starred when edited and can be unstarred', (
    tester,
  ) async {
    await _open(tester, journal, today);
    await _tap(tester, find.text('笔记'));
    await _tap(tester, find.byTooltip('收藏'));
    await _save(tester, '樱花开了');
    final note = journal.entries.single;
    expect(note.kind, Kind.note);
    expect(note.starred, isTrue);
    await _tap(tester, find.text('樱花开了'));
    await _save(tester, '河边的樱花开了 #随记');
    final updated = journal.entries.single;
    expect(updated.id, note.id);
    expect(updated.tags, ['随记']);
    expect(updated.starred, isTrue);
    await _tap(tester, find.byTooltip('取消收藏'));
    expect(journal.entries.single.starred, isFalse);
  });

  testWidgets('follow a migrated task to tomorrow and undo from that day', (
    tester,
  ) async {
    final tomorrow = offsetDay(today, 1);
    final source = journal.save(day: today, kind: Kind.task, text: '寄明信片');
    await _open(tester, journal, today);
    await _tap(tester, find.byTooltip('记录操作'));
    await _tap(tester, find.text('迁移任务'));
    await _tap(tester, find.text('明天'));
    expect(journal.onDay(today).single.movedTo, tomorrow);
    expect(journal.onDay(tomorrow).single.movedFrom, today);
    await _tap(tester, find.byTooltip('查看迁移日期'));
    expect(find.text('寄明信片'), findsOneWidget);
    expect(find.text('迁自 ${dateText(today)}'), findsOneWidget);
    await _tap(tester, find.text('撤销'));
    expect(journal.onDay(tomorrow), isEmpty);
    await _tap(tester, find.text('今天'));
    expect(journal.onDay(today).single.id, source.id);
    expect(find.bySemanticsLabel('完成任务'), findsOneWidget);
  });
}

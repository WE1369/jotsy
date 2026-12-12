import 'package:flutter_test/flutter_test.dart';
import 'package:folia/main.dart' as app;
import 'package:folia/model.dart';
import 'package:folia/style.dart';
import 'package:folia/masthead.dart';

void main() {
  late Journal journal;
  late DateTime today;
  setUp(() {
    journal = Journal();
    today = dayOnly(DateTime.now());
  });
  Future<void> start(WidgetTester t, {bool small = false}) async {
    t.view.physicalSize = small ? const Size(320, 690) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    if (small) t.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(app.Folia(journal: journal));
    await t.pumpAndSettle();
  }

  Future<void> press(WidgetTester t, Finder finder) async {
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    journal.dispose();
  }

  testWidgets(
    'calendar plus writes to selected date and appears in future index',
    (t) async {
      await start(t);
      await press(t, find.text('月历'));
      await press(t, find.byTooltip('下一月'));
      final target = DateTime(today.year, today.month + 1, 13);
      await press(t, find.bySemanticsLabel('${fullDate(target)}，0 条'));
      await press(t, find.byTooltip('快速记录'));
      await t.enterText(find.byType(TextField), '植物园写生 #画画');
      await t.pump();
      await press(t, find.text('保存'));
      expect(journal.onDay(target).single.tags, ['画画']);
      expect(journal.onDay(today), isEmpty);
      await press(t, find.text('索引'));
      await press(t, find.text('未来计划'));
      expect(find.textContaining('植物园写生', findRichText: true), findsOneWidget);
      await press(t, find.byTooltip('记录操作'));
      await press(t, find.textContaining('的日志'));
      expect(t.widget<WeekStrip>(find.byType(WeekStrip)).day, target);
      await finish(t);
    },
  );
  testWidgets(
    'logging continuously keeps the keyboard open and discard only drops the unsaved text',
    (t) async {
      await start(t, small: true);
      await press(t, find.byTooltip('快速记录'));
      await t.enterText(find.byType(TextField), '第一件事');
      await t.pump();
      await press(t, find.text('保存并继续'));
      expect(journal.entries.single.text, '第一件事');
      expect(t.widget<TextField>(find.byType(TextField)).controller?.text, '');
      await t.enterText(find.byType(TextField), '不要保存');
      await t.pump();
      await press(t, find.byTooltip('关闭'));
      await press(t, find.text('舍弃'));
      expect(journal.entries.single.text, '第一件事');
      expect(find.byType(TextField), findsNothing);
      await finish(t);
    },
  );
  testWidgets('an old task can be migrated into today and found by tag', (
    t,
  ) async {
    journal.save(day: offsetDay(today, -2), kind: Kind.task, text: '开窗 #日常');
    await start(t);
    await press(t, find.text('之前还有 1 项待办'));
    await press(t, find.byTooltip('记录操作'));
    await press(t, find.text('迁移任务'));
    await press(t, find.text('今天'));
    expect(journal.onDay(today).single.text, '开窗 #日常');
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await press(t, find.byTooltip('搜索'));
    await t.enterText(find.byType(TextField), '#日常');
    await t.pumpAndSettle();
    expect(find.textContaining('开窗', findRichText: true), findsNWidgets(2));
    await t.enterText(find.byType(TextField), 'never match this');
    await t.pumpAndSettle();
    expect(find.text('没有找到相关记录'), findsOneWidget);
    await finish(t);
  });
  testWidgets(
    'a swipe over the weekly strip changes the week, system back restores today',
    (t) async {
      await start(t);
      await t.fling(find.byType(WeekStrip), const Offset(-220, 0), 950);
      await t.pumpAndSettle();
      expect(
        t.widget<WeekStrip>(find.byType(WeekStrip)).day,
        offsetDay(today, 7),
      );
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(t.widget<WeekStrip>(find.byType(WeekStrip)).day, today);
      await finish(t);
    },
  );

  testWidgets(
    'a long note can be saved above the keyboard on a narrow screen',
    (t) async {
      await start(t, small: true);
      await press(t, find.text('笔记'));
      t.view.viewInsets = const FakeViewPadding(bottom: 330);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      final text = List.filled(22, '天快亮了，窗台落了一只麻雀。').join('\n');
      await t.enterText(find.byType(TextField), text);
      await t.pumpAndSettle();
      expect(t.getRect(find.text('保存')).bottom, lessThan(690 - 330));
      await press(t, find.text('保存'));
      expect(journal.entries.single.text, text);
      expect(journal.entries.single.kind, Kind.note);
      await finish(t);
    },
  );

  testWidgets('the month seal counts distinct dates and opens the month', (
    t,
  ) async {
    final first = DateTime(today.year, today.month, 1);
    journal.save(day: first, kind: Kind.note, text: '同一天的第一条');
    journal.save(day: first, kind: Kind.event, text: '同一天的第二条');
    journal.save(day: offsetDay(first, 1), kind: Kind.task, text: '第二天');
    journal.save(day: offsetDay(first, -1), kind: Kind.note, text: '上月末');
    await start(t, small: true);
    expect(find.bySemanticsLabel('本月有记录 2 天，打开月历'), findsOneWidget);
    await press(t, find.byType(MonthSeal));
    expect(find.byTooltip('下一月'), findsOneWidget);
    expect(find.text('${today.year}年${today.month}月'), findsOneWidget);
    await finish(t);
  });
}

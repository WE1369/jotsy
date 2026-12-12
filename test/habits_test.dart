import 'package:flutter_test/flutter_test.dart';
import 'package:folia/style.dart';
import 'package:folia/habits.dart';
import 'package:folia/model.dart';

void main() {
  final today = DateTime(2026, 12, 12);
  Future<Journal> pumpPage(
    WidgetTester t, {
    bool compact = false,
    Journal? journal,
  }) async {
    final j = journal ?? Journal();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = compact ? const Size(320, 640) : const Size(390, 844);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(
      MaterialApp(
        theme: Paper(compact).theme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(compact ? 1.35 : 1)),
          child: child!,
        ),
        home: Scaffold(
          body: HabitPage(journal: j, today: today),
        ),
      ),
    );
    await t.pumpAndSettle();
    return j;
  }

  testWidgets(
    'A suggested habit is created only after confirmation and can be archived or restored',
    (t) async {
      final j = await pumpPage(t);
      Future<void> tap(String title) async {
        await t.tap(find.text(title));
        await t.pumpAndSettle();
      }

      const name = '阅读 20 分钟';
      await tap(name);
      expect(j.habits, isEmpty);
      await tap('创建习惯');
      expect(j.habits.single.title, name);
      await t.tap(find.bySemanticsLabel(RegExp('2026年12月12日')));
      await t.pumpAndSettle();
      expect(j.habits.single.checks, {'2026-12-12'});
      await tap(name);
      expect(find.text('连续 1 天'), findsOneWidget);
      await tap('归档');
      expect(j.habits.single.archived, isTrue);
      await t.tap(find.byTooltip('已归档'));
      await t.pumpAndSettle();
      await t.tap(find.text(name).last);
      await t.pumpAndSettle();
      await tap('恢复');
      expect(j.habits.single.archived, isFalse);
      expect(j.habits.single.checks, {'2026-12-12'});
    },
  );
  testWidgets(
    'A narrow screen allows past edits on a Sunday-start week but no future checks',
    (t) async {
      final j = Journal()..setWeekStart(true);
      j.saveHabit(title: '散步', color: 4, start: DateTime(2026, 11, 28));
      await pumpPage(t, compact: true, journal: j);
      await t.tap(find.byTooltip('上一周'));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(RegExp('2026年11月29日')));
      await t.pumpAndSettle();
      expect(j.habits.single.checks, {'2026-11-29'});
      await t.tap(find.text('本周'));
      await t.pumpAndSettle();
      await t.tap(find.text('散步'));
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(RegExp('2026年12月13日')));
      await t.pumpAndSettle();
      expect(j.habits.single.checks, {'2026-11-29'});
      await t.tap(find.byTooltip('上个月'));
      await t.pumpAndSettle();
      expect(find.text('2026年11月 · 1 天'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Edits preserve prior check-ins, and deletion requires confirmation',
    (t) async {
      final j = Journal();
      final habit = j.saveHabit(
        title: '散步',
        color: 0,
        start: DateTime(2026, 12, 1),
      );
      j.toggleHabit(habit.id, today);
      await pumpPage(t, journal: j);
      Future<void> tap(String title) async {
        await t.tap(find.text(title).last);
        await t.pumpAndSettle();
      }

      await tap('散步');
      await tap('编辑');
      await t.enterText(find.byType(TextField), '散步十分钟');
      await tap('保存');
      expect(j.habits.single.title, '散步十分钟');
      expect(j.habits.single.checks, {'2026-12-12'});
      expect(j.habits.single.start, DateTime(2026, 12, 1));
      await tap('删除');
      await tap('取消');
      expect(j.habits, hasLength(1));
      await tap('删除');
      await tap('删除');
      expect(j.habits, isEmpty);
    },
  );
}

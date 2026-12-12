import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folia/model.dart';
import 'package:folia/settings.dart';
import 'package:folia/style.dart';

const _channel = MethodChannel('folia/files');

Future<Journal> _start(
  WidgetTester tester, {
  Future<Object?> Function(MethodCall call)? handler,
}) async {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, handler);
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  final journal = Journal();
  journal.save(day: DateTime(2026, 12, 12), kind: Kind.note, text: '旧笔记');
  await tester.pumpWidget(
    ListenableBuilder(
      listenable: journal,
      builder: (_, _) => MaterialApp(
        theme: Paper(journal.dark ?? false).theme(),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () => openSettings(ctx, journal),
              child: const Text('设置'),
            ),
          ),
        ),
      ),
    ),
  );
  await _tap(tester, '设置');
  return journal;
}

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button.first);
  await tester.pumpAndSettle();
  await tester.tap(button.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('appearance and week preferences update on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final j = await _start(tester);
    await _tap(tester, '深色');
    expect(j.dark, isTrue);
    await _tap(tester, '每周从周日开始');
    expect(j.sunday, isTrue);
    await _tap(tester, '浅色');
    expect(j.dark, isFalse);
    await _tap(tester, '跟随系统');
    expect(j.dark, isNull);
    await _tap(tester, '子弹笔记入门');
    expect(find.text('迁移'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('export hands the exact UTF-8 snapshot to the document picker', (
    tester,
  ) async {
    MethodCall? request;
    final j = await _start(
      tester,
      handler: (call) async {
        request = call;
        return true;
      },
    );
    await _tap(tester, '导出备份');
    expect(request!.method, 'save');
    expect(request!.arguments['text'], j.backup());
    expect(
      request!.arguments['name'],
      'Bullet-Journal-${dayKey(DateTime.now())}.json',
    );
    expect(find.text('备份已保存'), findsOneWidget);
  });

  testWidgets('cancel, invalid and oversized files preserve the journal', (
    tester,
  ) async {
    int n = 0;
    final j = await _start(
      tester,
      handler: (call) async {
        n++;
        if (n == 1) return null;
        if (n == 2) return 'bad data';
        throw PlatformException(code: 'too_large');
      },
    );
    final original = j.backup();
    for (int i = 0; i < 3; i++) {
      await _tap(tester, '从备份恢复');
      expect(j.backup(), original);
      expect(find.text('替换并恢复'), findsNothing);
      if (i == 1) expect(find.textContaining('备份格式无效'), findsOneWidget);
      if (i == 2) expect(find.textContaining('25 MB'), findsOneWidget);
    }
  });

  testWidgets('preview must be confirmed and replacement can be undone', (
    tester,
  ) async {
    final incoming = Journal();
    incoming.saveHabit(title: '写日记', color: 1, start: DateTime(2026, 12, 12));
    final j = await _start(tester, handler: (call) async => incoming.backup());
    final original = j.backup();
    await _tap(tester, '从备份恢复');
    expect(find.textContaining('0 条记录和 1 个习惯'), findsOneWidget);
    expect(j.backup(), original);
    await _tap(tester, '取消');
    expect(j.backup(), original);
    await _tap(tester, '从备份恢复');
    await _tap(tester, '替换并恢复');
    expect(j.backup(), incoming.backup());
    await _tap(tester, '撤销');
    expect(j.backup(), original);
  });
}

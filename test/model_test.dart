import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folia/model.dart';

void main() {
  final leap = DateTime(2024, 2, 29);
  final march = DateTime(2024, 3);
  late Journal book;
  setUp(() => book = Journal());

  test('the day index survives habit edits and tracks imports and undo', () {
    final entry = book.save(day: leap, kind: Kind.note, text: '摘抄');
    final rows = book.onDay(leap);
    book.saveHabit(title: '阅读', color: 2, start: leap);
    book.setWeekStart(true);
    expect(identical(book.onDay(DateTime(2024, 2, 29, 18)), rows), isTrue);
    final other = Journal()..save(day: march, kind: Kind.note, text: '三月');
    book.restore(other.backup());
    expect(book.onDay(leap), isEmpty);
    expect(book.onDay(march).single.text, '三月');
    book.undo();
    expect(book.onDay(leap).single.id, entry.id);
    expect(book.onDay(march), isEmpty);
  });

  test('civil dates cover leap years, month boundaries and local time', () {
    expect(dayKey(DateTime(2024, 2, 29, 21)), '2024-02-29');
    expect(dayOnly(DateTime(2024, 2, 29, 7).toUtc()), leap);
    expect(offsetDay(march, -1), leap);
    expect(offsetDay(DateTime(2023, 12, 31, 23), 1), DateTime(2024));
    expect(offsetDay(DateTime(2026, 3, 8), 1), DateTime(2026, 3, 9));
  });

  test('clean Unicode tags keep first-seen order and exclude punctuation', () {
    final entry = book.save(
      day: leap,
      kind: Kind.note,
      text: '  看书 #随记。#two #随记 ＃清单-二，#café_3！#  ',
    );
    expect(entry.tags, ['随记', 'two', '清单-二', 'café_3']);
    expect(entry.text.startsWith('看书'), isTrue);
    expect(entry.tags.clear, throwsUnsupportedError);
    expect(book.entries.clear, throwsUnsupportedError);
    expect(book.onDay(leap).clear, throwsUnsupportedError);
    final edited = book.save(
      id: entry.id,
      day: leap,
      kind: Kind.note,
      text: '摘抄 #新书',
    );
    expect(edited.tags, ['新书']);
    expect(entry.tags.first, '随记');
  });

  test(
    'data mutations notify synchronously; preference changes survive undo',
    () {
      var calls = 0;
      book.addListener(() => calls++);
      final task = book.save(day: leap, kind: Kind.task, text: '散步');
      expect(calls, 1);
      book.toggle(task.id);
      final edited = book.save(
        id: task.id,
        day: leap,
        kind: Kind.task,
        text: '慢走',
      );
      expect(edited.done, isTrue);
      book.star(task.id);
      expect(book.entries.single.starred, isTrue);
      book.save(id: task.id, day: leap, kind: Kind.event, text: '慢走');
      expect(book.entries.single.done, isFalse);
      book.setDark(true);
      book.setWeekStart(true);
      final before = calls;
      book.toggle(task.id);
      expect(calls, before);
      book.undo();
      expect(book.canUndo, isFalse);
      expect(book.entries.single.done, isTrue);
      expect(book.entries.single.starred, isTrue);
      expect(book.dark, isTrue);
      expect(book.sunday, isTrue);
      book.setDark(null);
      expect(book.dark, isNull);
      book.remove(task.id);
      expect(book.entries, isEmpty);
      book.undo();
      expect(book.entries.single.id, task.id);
    },
  );

  test(
    'manual ordering adjusts only slots for that day and survives a backup',
    () {
      for (final text in ['1', 'a', '2', 'b', '3']) {
        book.save(
          day: int.tryParse(text) == null ? march : leap,
          kind: Kind.note,
          text: text,
        );
      }
      book.reorder(leap, 0, 2);
      expect(book.entries.map((e) => e.text), ['2', 'a', '3', 'b', '1']);
      book.reorder(leap, 2, 1);
      expect(book.onDay(leap).map((e) => e.text), ['2', '1', '3']);
      expect(book.onDay(march).map((e) => e.text), ['a', 'b']);
      final restored = Journal()..restore(book.backup());
      expect(restored.onDay(leap).map((e) => e.text), ['2', '1', '3']);
      final id = book.onDay(leap).first.id;
      book.save(id: id, day: march, kind: Kind.note, text: '2');
      expect(book.onDay(march).last.id, id);
    },
  );

  test('migration appends a linked task and leaves an inert source; undo is atomic', () {
    final task = book.save(
      day: leap,
      kind: Kind.task,
      text: '喝水 #生活',
      starred: true,
      minute: 720,
    );
    book.save(day: march, kind: Kind.event, text: '健身');
    final before = book.backup();
    final moved = book.migrate(task.id, march);
    expect(book.onDay(leap).single.movedTo, march);
    expect(book.onDay(march).last.id, isNot(task.id));
    expect(moved.movedFrom, leap);
    expect(moved.tags, ['生活']);
    expect(moved.starred, isTrue);
    expect(moved.minute, 720);
    expect(moved.done, isFalse);
    final after = book.backup();
    book.toggle(task.id);
    book.star(task.id);
    expect(() => book.migrate(task.id, march), throwsStateError);
    expect(book.backup(), after);
    book.undo();
    expect(book.backup(), before);
    final restored = Journal()..restore(after);
    expect(restored.onDay(leap).single.movedTo, march);
    restored.toggle(moved.id);
    expect(restored.onDay(march).last.done, isTrue);
  });

  test('invalid dates, non-tasks and completed tasks cannot be migrated', () {
    final task = book.save(day: leap, kind: Kind.task, text: '散步');
    expect(
      () => book.migrate(task.id, DateTime(2024, 2, 29, 10)),
      throwsArgumentError,
    );
    book.toggle(task.id);
    expect(() => book.migrate(task.id, march), throwsStateError);
    final note = book.save(day: leap, kind: Kind.note, text: '想法');
    expect(() => book.migrate(note.id, march), throwsStateError);
    expect(book.onDay(march), isEmpty);
  });

  test(
    'checks respect start date and survive edits, archival, deletion undo',
    () {
      final habit = book.saveHabit(title: '练琴', color: 1, start: leap);
      book.toggleHabit(habit.id, offsetDay(leap, -1));
      expect(book.habits.single.checks, isEmpty);
      book.toggleHabit(habit.id, leap);
      book.toggleHabit(habit.id, march);
      book.toggleHabit(habit.id, march);
      final edited = book.saveHabit(
        id: habit.id,
        title: '钢琴',
        color: 3,
        start: leap,
      );
      expect(edited.checks, {'2024-02-29'});
      expect(edited.checks.clear, throwsUnsupportedError);
      book.archiveHabit(habit.id);
      book.toggleHabit(habit.id, leap);
      expect(book.habits.single.archived, isTrue);
      expect(book.habits.single.checks, edited.checks);
      book.archiveHabit(habit.id);
      expect(book.habits.single.archived, isFalse);
      book.removeHabit(habit.id);
      expect(book.habits, isEmpty);
      book.undo();
      expect(book.habits.single.checks, edited.checks);
    },
  );

  test('malformed imports leave journal, preferences and undo unchanged', () {
    book.save(day: leap, kind: Kind.event, text: '开会', minute: 0);
    book.saveHabit(title: '阅读', color: 1, start: leap);
    book.setDark(false);
    final valid = book.backup();
    final validMap = jsonDecode(valid) as Map<String, dynamic>;
    String mutation(void Function(Map<String, dynamic>) change) {
      final copy = jsonDecode(valid) as Map<String, dynamic>;
      change(copy);
      return jsonEncode(copy);
    }

    for (final invalid in [
      '{}',
      'null',
      '[]',
      valid.substring(0, valid.length - 1),
      mutation((m) => m['version'] = 2),
      mutation((m) => m['entries'] = [null]),
      mutation((m) => m['entries'][0]['day'] = '2024-02-30'),
      mutation((m) => m['entries'][0]['minute'] = 1440),
      mutation((m) => m['entries'][0]['kind'] = 'unknown'),
      mutation((m) => m['entries'][0]['done'] = true),
      mutation((m) => m['entries'].add(validMap['entries'][0])),
      mutation((m) => m['habits'][0]['color'] = 5),
      mutation((m) => m['habits'][0]['checks'] = ['2024-02-30']),
      mutation((m) => m['habits'][0]['checks'] = ['2024-02-29', '2024-02-29']),
      mutation((m) => m.remove('habits')),
    ]) {
      expect(() => book.restore(invalid), throwsFormatException);
      expect(book.backup(), valid);
    }
    book.undo();
    expect(book.habits, isEmpty);
    expect(book.entries.single.minute, 0);
    expect(book.dark, isFalse);
  });

  group('atomic storage', () {
    late Directory folder;
    late File main;
    Journal fresh() => Journal(directory: folder);
    setUp(() async {
      folder = await Directory.systemTemp.createTemp('folia-test-');
      main = File('${folder.path}/folia.json');
      book = fresh();
      await book.load();
    });
    tearDown(() async {
      await book.flush();
      await folder.delete(recursive: true);
    });

    test(
      'concurrent edits and flush produce a valid last snapshot on disk',
      () async {
        expect(book.entries, isEmpty);
        expect(book.habits, isEmpty);
        expect(book.problem, isNull);
        book.save(day: leap, kind: Kind.note, text: '🌱\n第二行 #生活');
        final saving = book.flush();
        await Future<void>.delayed(Duration.zero);
        for (var i = 0; i < 60; i++) {
          book.save(day: march, kind: Kind.task, text: '笔记 $i');
        }
        book.reorder(march, 59, 0);
        final h = book.saveHabit(title: '早起', color: 0, start: leap);
        book.toggleHabit(h.id, leap);
        book.setDark(true);
        book.setWeekStart(true);
        await Future.wait([saving, book.flush()]);
        final check = fresh();
        await check.load();
        expect(check.problem, isNull);
        expect(check.backup(), book.backup());
        expect(check.canUndo, isFalse);
        expect(check.onDay(leap).single.text, contains('🌱'));
        expect(check.onDay(march).first.text, '笔记 59');
        expect(await File('${main.path}.pending').exists(), isFalse);
      },
    );

    test(
      'a truncated main file falls back to the previous valid snapshot',
      () async {
        book.save(day: leap, kind: Kind.note, text: 'first');
        await book.flush();
        book.save(day: leap, kind: Kind.note, text: 'second');
        await book.flush();
        await main.writeAsString('{"format":"fol');
        book = fresh();
        await book.load();
        expect(book.problem, isNotNull);
        expect(book.entries.single.text, 'first');
        book.save(day: march, kind: Kind.note, text: 'third');
        await book.flush();
        expect(book.problem, isNull);
        final check = fresh();
        await check.load();
        expect(check.entries.map((e) => e.text), ['first', 'third']);
      },
    );

    test(
      'unreadable storage remains untouched until an explicit valid import',
      () async {
        await main.writeAsBytes([0xff, 0xfe, 0xff]);
        await book.load();
        expect(book.problem, isNotNull);
        book.save(day: leap, kind: Kind.task, text: 'offline');
        await book.flush();
        expect(await main.readAsBytes(), [0xff, 0xfe, 0xff]);
        final copy = Journal()
          ..save(day: leap, kind: Kind.note, text: 'recovered');
        book.restore(copy.backup());
        await book.flush();
        expect(book.problem, isNull);
        expect(await main.readAsString(), copy.backup());
        book.undo();
        expect(book.entries.single.text, 'offline');
      },
    );

    test('failed writes are reported and a later flush retries', () async {
      final path = '${folder.path}/locked';
      await File(path).writeAsString('obstruction');
      book = Journal(directory: Directory(path));
      book.save(day: leap, kind: Kind.note, text: 'retry');
      await book.flush();
      expect(book.problem, isNotNull);
      await File(path).delete();
      await book.flush();
      expect(book.problem, isNull);
      final check = Journal(directory: Directory(path));
      await check.load();
      expect(check.entries.single.text, 'retry');
    });
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

DateTime dayOnly(DateTime d) => offsetDay(d, 0);

/// Construct a civil date instead of adding 24 hours across a DST boundary.
DateTime offsetDay(DateTime d, int delta) {
  final local = d.toLocal();
  return DateTime(local.year, local.month, local.day + delta);
}

String dayKey(DateTime d) {
  final local = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}';
}

enum Kind { task, event, note }

final _tag = RegExp(
  r'[#＃]([\p{L}\p{N}_][\p{L}\p{M}\p{N}_]*(?:-[\p{L}\p{M}\p{N}_]+)*)',
  unicode: true,
);

@immutable
class Entry {
  Entry({
    required this.id,
    required this.text,
    required this.kind,
    required this.day,
    this.done = false,
    this.starred = false,
    this.minute,
    this.movedTo,
    this.movedFrom,
  }) : tags = List.unmodifiable({
         for (final match in _tag.allMatches(text)) match[1]!,
       });

  final String id;
  final String text;
  final Kind kind;
  final DateTime day;
  final bool done;
  final bool starred;
  final int? minute;
  final DateTime? movedTo;
  final DateTime? movedFrom;
  final List<String> tags;

  Entry _mark({bool? done, bool? starred, DateTime? movedTo}) => Entry(
    id: id,
    day: day,
    kind: kind,
    text: text,
    done: done ?? this.done,
    starred: starred ?? this.starred,
    minute: minute,
    movedFrom: movedFrom,
    movedTo: movedTo ?? this.movedTo,
  );

  Map<String, Object?> _json() => {
    'id': id,
    'text': text,
    'kind': kind.name,
    'day': dayKey(day),
    'done': done,
    'starred': starred,
    'minute': minute,
    'movedTo': movedTo == null ? null : dayKey(movedTo!),
    'movedFrom': movedFrom == null ? null : dayKey(movedFrom!),
  };
}

@immutable
class Habit {
  Habit({
    required this.id,
    required this.title,
    required this.color,
    required this.start,
    Set<String> checks = const {},
    this.archived = false,
  }) : checks = Set.unmodifiable(checks);

  final String id;
  final String title;
  final int color;
  final DateTime start;
  final Set<String> checks;
  final bool archived;

  Habit _mark({Set<String>? checks, bool? archived}) => Habit(
    id: id,
    title: title,
    color: color,
    start: start,
    checks: checks ?? this.checks,
    archived: archived ?? this.archived,
  );

  Map<String, Object?> _json() => {
    'id': id,
    'title': title,
    'color': color,
    'start': dayKey(start),
    'checks': checks.toList(),
    'archived': archived,
  };
}

class Journal extends ChangeNotifier {
  Journal({this._directory});

  final Directory? _directory;
  final _random = Random.secure();
  String _newId() =>
      base64Url.encode(List.generate(15, (_) => _random.nextInt(256)));

  _Book _book = const _Book();
  _Book? _undo;
  bool _disposed = false;
  String? _problem;

  List<Entry> get entries => _book.entries;
  List<Habit> get habits => _book.habits;
  bool? get dark => _book.dark;
  bool get sunday => _book.sunday;
  bool get canUndo => _undo != null;
  String? get problem => _problem;

  // A month grid asks for dozens of dates in one frame. Immutable list identity
  // invalidates the index on edits, undo and imports, but not preference changes.
  List<Entry>? _indexedEntries;
  final _byDay = <DateTime, List<Entry>>{};

  List<Entry> onDay(DateTime day) {
    if (!identical(_indexedEntries, entries)) {
      _byDay.clear();
      for (final entry in entries) {
        (_byDay[entry.day] ??= []).add(entry);
      }
      _byDay.updateAll((_, rows) => List.unmodifiable(rows));
      _indexedEntries = entries;
    }
    return _byDay[dayOnly(day)] ?? const [];
  }

  void _update({List<Entry>? entries, List<Habit>? habits}) {
    _undo = _book;
    _commit(
      _Book(
        entries: entries == null ? this.entries : List.unmodifiable(entries),
        habits: habits == null ? this.habits : List.unmodifiable(habits),
        dark: dark,
        sunday: sunday,
      ),
    );
  }

  void undo() {
    final previous = _undo;
    if (previous == null) return;
    _undo = null;
    _commit(previous);
  }

  void setDark(bool? value) {
    if (dark == value) return;
    _undo = _undo?.preferences(value, _undo!.sunday);
    _commit(_book.preferences(value, sunday));
  }

  void setWeekStart(bool sunday) {
    if (this.sunday == sunday) return;
    _undo = _undo?.preferences(_undo!.dark, sunday);
    _commit(_book.preferences(dark, sunday));
  }

  Entry save({
    String? id,
    required DateTime day,
    required Kind kind,
    required String text,
    bool starred = false,
    int? minute,
  }) {
    if (text.trim().isEmpty) throw ArgumentError.value(text, 'text');
    if (minute != null) RangeError.checkValueInInterval(minute, 0, 1439);
    final index = id == null ? -1 : entries.indexWhere((e) => e.id == id);
    if (id != null && index < 0) throw ArgumentError.value(id, 'id');
    final old = index < 0 ? null : entries[index];
    if (old != null && old.movedTo != null) return old;
    final date = dayOnly(day);
    final saved = Entry(
      id: id ?? _newId(),
      text: text.trim(),
      day: date,
      kind: kind,
      starred: starred,
      minute: minute,
      done: old != null && old.kind == kind && old.done,
      movedFrom: kind == Kind.task ? old?.movedFrom : null,
    );
    final next = entries.toList();
    if (old != null && old.day == date) {
      next[index] = saved;
    } else {
      if (old != null) next.removeAt(index);
      next.add(saved);
    }
    _update(entries: next);
    return saved;
  }

  void toggle(String id) {
    final i = entries.indexWhere((item) => item.id == id);
    if (i == -1) return;
    final item = entries[i];
    if (item.kind != Kind.task || item.movedTo != null) return;
    _update(entries: entries.toList()..[i] = item._mark(done: !item.done));
  }

  void star(String id) {
    final i = entries.indexWhere((item) => item.id == id);
    if (i == -1 || entries[i].movedTo != null) return;
    final item = entries[i];
    _update(
      entries: entries.toList()..[i] = item._mark(starred: !item.starred),
    );
  }

  void remove(String id) {
    final i = entries.indexWhere((item) => item.id == id);
    if (i != -1) _update(entries: entries.toList()..removeAt(i));
  }

  /// History and the new task are committed and undone as one operation.
  Entry migrate(String id, DateTime target) {
    final i = entries.indexWhere((item) => item.id == id);
    if (i == -1) throw ArgumentError.value(id, 'id');
    final item = entries[i];
    if (item.kind != Kind.task || item.done || item.movedTo != null) {
      throw StateError('仅可迁移未完成的任务');
    }
    final date = dayOnly(target);
    if (date == item.day) throw ArgumentError.value(target, 'target');
    final moved = Entry(
      id: _newId(),
      kind: Kind.task,
      text: item.text,
      day: date,
      minute: item.minute,
      starred: item.starred,
      movedFrom: item.day,
    );
    _update(
      entries: entries.toList()
        ..[i] = item._mark(movedTo: date)
        ..add(moved),
    );
    return moved;
  }

  void reorder(DateTime day, int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    final date = dayOnly(day);
    final slots = [
      for (final (i, item) in entries.indexed)
        if (item.day == date) i,
    ];
    final order = [for (final i in slots) entries[i]];
    order.insert(newIndex, order.removeAt(oldIndex));
    final next = entries.toList();
    for (final (i, slot) in slots.indexed) {
      next[slot] = order[i];
    }
    _update(entries: next);
  }

  Habit saveHabit({
    String? id,
    required String title,
    required int color,
    required DateTime start,
  }) {
    if (title.trim().isEmpty) throw ArgumentError.value(title, 'title');
    RangeError.checkValueInInterval(color, 0, 4);
    final index = id == null ? -1 : habits.indexWhere((h) => h.id == id);
    if (id != null && index < 0) throw ArgumentError.value(id, 'id');
    final old = index < 0 ? null : habits[index];
    final date = dayOnly(start);
    final habit = Habit(
      id: id ?? _newId(),
      title: title.trim(),
      color: color,
      start: date,
      checks: old?.checks ?? const {},
      archived: old?.archived ?? false,
    );
    final next = habits.toList();
    if (old == null) {
      next.add(habit);
    } else {
      next[index] = habit;
    }
    _update(habits: next);
    return habit;
  }

  void toggleHabit(String id, DateTime day) {
    final i = habits.indexWhere((h) => h.id == id);
    if (i == -1) return;
    final habit = habits[i];
    if (habit.archived || dayOnly(day).isBefore(habit.start)) return;
    final checks = habit.checks.toSet();
    if (!checks.add(dayKey(day))) checks.remove(dayKey(day));
    _update(habits: habits.toList()..[i] = habit._mark(checks: checks));
  }

  void archiveHabit(String id) {
    final i = habits.indexWhere((h) => h.id == id);
    if (i == -1) return;
    _update(
      habits: habits.toList()
        ..[i] = habits[i]._mark(archived: !habits[i].archived),
    );
  }

  void removeHabit(String id) {
    final i = habits.indexWhere((h) => h.id == id);
    if (i != -1) _update(habits: habits.toList()..removeAt(i));
  }

  String backup() => _book.encode();

  void restore(String json) {
    final imported = _Book.decode(json);
    _undo = _book;
    _blocked = false;
    _problem = null;
    _commit(imported);
  }

  // A failed initial read must never let an empty book overwrite the user's file.
  // We allow in-memory edits and export until they explicitly restore or reload.
  bool _blocked = false;
  bool _dirty = false;
  bool _saving = false;
  String? _lastGood;
  Future<void> _writes = Future.value();
  File _file(String suffix) => File('${_directory!.path}/folia.json$suffix');

  Future<void> load() async {
    if (_directory == null) return;
    await flush();
    if (_dirty && !_blocked) return;
    final before = _book;
    var broken = false;
    _Book? result;
    String? raw;
    for (final suffix in ['', '.pending', '.previous']) {
      try {
        final file = _file(suffix);
        if (!await file.exists()) continue;
        final text = await file.readAsString();
        result = _Book.decode(text);
        raw = text;
        break;
      } on FileSystemException {
        broken = true;
      } on FormatException {
        broken = true;
      }
    }
    if (_disposed || !identical(before, _book)) return;
    _blocked = result == null && broken;
    _lastGood = raw;
    if (_blocked) {
      _problem = '无法读取本地日志，已暂停写入。请先导出当前记录，再从备份恢复。';
    } else {
      _book = result ?? const _Book();
      _undo = null;
      _dirty = false;
      _problem = broken ? '日志文件异常，已读取备用副本。请核对并导出备份。' : null;
    }
    notifyListeners();
  }

  void _commit(_Book book) {
    _book = book;
    if (_directory != null) {
      _dirty = true;
      _scheduleWrite();
    }
    notifyListeners();
  }

  void _scheduleWrite() {
    if (_saving || _blocked || !_dirty) return;
    _saving = true;
    _writes = Future(_drain);
  }

  Future<void> flush() async {
    _scheduleWrite();
    while (_saving) {
      await _writes;
    }
  }

  Future<void> _replace(File file, String contents) async {
    final temp = File('${file.path}.pending');
    await temp.writeAsString(contents, flush: true);
    await temp.rename(file.path);
  }

  Future<void> _drain() async {
    final previousError = _problem;
    try {
      await _directory!.create(recursive: true);
      while (_dirty) {
        final data = backup();
        _dirty = false;
        await _replace(_file('.previous'), _lastGood ?? data);
        await _replace(_file(''), data);
        _lastGood = data;
        _problem = null;
      }
    } on FileSystemException {
      _dirty = true;
      _problem = '未能保存到本机，请检查存储空间并及时导出备份。';
    } finally {
      _saving = false;
      if (!_disposed && previousError != _problem) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

@immutable
class _Book {
  const _Book({
    this.entries = const [],
    this.habits = const [],
    this.dark,
    this.sunday = false,
  });
  final List<Entry> entries;
  final List<Habit> habits;
  final bool? dark;
  final bool sunday;

  _Book preferences(bool? dark, bool sunday) =>
      _Book(entries: entries, habits: habits, dark: dark, sunday: sunday);

  String encode() => jsonEncode({
    'format': 'folia',
    'version': 1,
    'dark': dark,
    'sunday': sunday,
    'entries': entries.map((e) => e._json()).toList(),
    'habits': habits.map((h) => h._json()).toList(),
  });

  static _Book decode(String json) {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      if (map['format'] != 'folia' ||
          map['version'] != 1 ||
          !map.containsKey('dark')) {
        throw const FormatException('不支持的备份版本');
      }
      final ids = <String>{};
      String uniqueId(Map<String, dynamic> row) {
        final id = _nonEmpty(row['id']);
        if (!ids.add(id)) throw const FormatException('重复的记录编号');
        return id;
      }

      final entries = <Entry>[];
      for (final Map<String, dynamic> row in map['entries'] as List) {
        final kind = Kind.values.byName(row['kind'] as String);
        final day = _date(row['day']);
        final done = row['done'] as bool;
        final minute = row['minute'] as int?;
        final movedTo = row['movedTo'] == null ? null : _date(row['movedTo']);
        final movedFrom = row['movedFrom'] == null
            ? null
            : _date(row['movedFrom']);
        if (!row.keys.toSet().containsAll(['minute', 'movedTo', 'movedFrom']) ||
            (minute != null && (minute < 0 || minute > 1439)) ||
            (kind != Kind.task &&
                (done || movedTo != null || movedFrom != null)) ||
            (movedTo != null && (movedTo == day || done))) {
          throw const FormatException('记录格式错误');
        }
        entries.add(
          Entry(
            id: uniqueId(row),
            text: _nonEmpty(row['text']),
            kind: kind,
            day: day,
            done: done,
            starred: row['starred'] as bool,
            minute: minute,
            movedTo: movedTo,
            movedFrom: movedFrom,
          ),
        );
      }
      final habits = <Habit>[];
      for (final Map<String, dynamic> row in map['habits'] as List) {
        final color = row['color'] as int;
        RangeError.checkValueInInterval(color, 0, 4);
        final checks = <String>{};
        for (final day in row['checks'] as List) {
          if (!checks.add(dayKey(_date(day)))) {
            throw const FormatException('重复的习惯打卡');
          }
        }
        habits.add(
          Habit(
            id: uniqueId(row),
            title: _nonEmpty(row['title']),
            color: color,
            start: _date(row['start']),
            archived: row['archived'] as bool,
            checks: checks,
          ),
        );
      }
      return _Book(
        entries: List.unmodifiable(entries),
        habits: List.unmodifiable(habits),
        dark: map['dark'] as bool?,
        sunday: map['sunday'] as bool,
      );
    } on TypeError {
      throw const FormatException('备份不完整或格式错误');
    } on ArgumentError {
      throw const FormatException('备份中的值无效');
    }
  }

  static String _nonEmpty(Object? value) {
    if (value is! String || value.trim().isEmpty) {
      throw const FormatException('备份缺少必要内容');
    }
    return value;
  }

  static DateTime _date(Object? value) {
    final date = DateTime.tryParse(value as String);
    if (date == null || dayKey(date) != value) {
      throw const FormatException('日期无效');
    }
    return date;
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'model.dart';
import 'style.dart';

bool _registeredFonts = false;

Future<void> openSettings(BuildContext context, Journal journal) {
  if (!_registeredFonts) {
    _registeredFonts = true;
    LicenseRegistry.addLicense(() async* {
      for (final name in ['Fraunces', 'Noto']) {
        final license = await rootBundle.loadString(
          'assets/fonts/OFL-$name.txt',
        );
        yield LicenseEntryWithLineBreaks([
          name == 'Noto' ? 'Noto Serif SC' : name,
        ], license);
      }
    });
  }
  return Navigator.of(context)
      .push<void>(MaterialPageRoute(builder: (_) => _Settings(journal)));
}

class _Settings extends StatefulWidget {
  const _Settings(this.journal);
  final Journal journal;

  @override
  State<_Settings> createState() => _SettingsState();
}

// Validate with the actual importer. A malformed or cancelled preview never
// touches the open journal, its settings, its file or its undo history.
(int, int) _preview(String raw) {
  final temp = Journal();
  try {
    temp.restore(raw);
    return (temp.entries.length, temp.habits.length);
  } finally {
    temp.dispose();
  }
}

class _SettingsState extends State<_Settings> {
  static const _files = MethodChannel('folia/files');
  Journal get journal => widget.journal;
  String? _status;
  bool get _busy => _status != null;

  Future<void> _export() async {
    final saved = await _files.invokeMethod<bool>('save', {
      'name': 'Bullet-Journal-${dayKey(DateTime.now())}.json',
      'text': journal.backup(),
    });
    if (mounted && saved == true) notifyUser(context, '备份已保存');
  }

  Future<void> _restore() async {
    final raw = await _files.invokeMethod<String>('open');
    if (!mounted || raw == null) return;
    final (entries, habits) = raw.length > 262144
        ? await compute(_preview, raw)
        : _preview(raw);
    if (!mounted) return;

    setState(() => _status = '请确认恢复内容');
    final accepted = await confirm(
      context,
      '从备份恢复？',
      '备份中有 $entries 条记录和 $habits 个习惯。\n\n'
          '恢复会替换本机的 ${journal.entries.length} 条记录、${journal.habits.length} 个习惯和设置。'
          '建议先导出当前内容。',
      '替换并恢复',
    );
    if (!mounted || !accepted) return;
    setState(() => _status = '正在恢复…');
    journal.restore(raw);
    final restoredEntries = journal.entries;
    final restoredHabits = journal.habits;
    await journal.flush();
    if (!mounted) return;
    notifyUser(
      context,
      journal.problem ?? '已恢复 $entries 条记录和 $habits 个习惯',
      undo: () {
        // The snackbar may survive a route change. Never undo a subsequent edit.
        if (journal.canUndo &&
            identical(journal.entries, restoredEntries) &&
            identical(journal.habits, restoredHabits)) {
          journal.undo();
        }
      },
    );
  }

  Future<void> _transfer({required bool importing}) async {
    if (_busy) return;
    setState(() => _status = importing ? '正在读取…' : '正在导出…');
    String? error;
    try {
      await (importing ? _restore() : _export());
    } on FormatException {
      error = '备份格式无效，请选择本应用导出的 JSON 文件。';
    } on PlatformException catch (e) {
      error = switch (e.code) {
        'too_large' => '备份文件不能超过 25 MB。',
        'busy' => '请先完成当前文件操作。',
        'picker' => '无法打开系统文件选择器。',
        _ => importing ? '无法读取备份，请检查文件。' : '无法保存备份，请检查存储空间。',
      };
    } on MissingPluginException {
      error = '当前设备无法使用系统文件选择器。';
    } finally {
      if (mounted) {
        setState(() => _status = null);
        if (error != null) notifyUser(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final caption = TextStyle(color: p.sub, fontSize: 13, height: 1.65);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '返回',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(LucideIcons.arrowLeft),
        ),
        centerTitle: false,
        titleSpacing: 0,
        title: heading(context, '设置', size: 24),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: journal,
          builder: (_, _) => ListView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            children: [
              _label('外观'),
              _Appearance(journal),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('每周从周日开始'),
                value: journal.sunday,
                onChanged: journal.setWeekStart,
              ),
              const Divider(),
              const SizedBox(height: 22),
              _label(_status ?? '备份与恢复'),
              _row(
                LucideIcons.fileDown,
                '导出备份',
                _busy ? null : () => _transfer(importing: false),
              ),
              _row(
                LucideIcons.folderOpen,
                '从备份恢复',
                _busy ? null : () => _transfer(importing: true),
              ),
              const SizedBox(height: 6),
              Text('日志保存在本机，卸载前请先备份。导出的 JSON 文件未经加密，请妥善保管。', style: caption),
              const SizedBox(height: 22),
              const Divider(),
              const SizedBox(height: 22),
              _label('关于'),
              _row(LucideIcons.bookOpen, '子弹笔记入门', () => _guide(context)),
              _row(
                LucideIcons.fileText,
                '开源许可',
                () => showLicensePage(
                  context: context,
                  applicationName: 'Bullet Journal',
                  applicationVersion: '1.1.0',
                ),
              ),
              const SizedBox(height: 26),
              Text(
                'Bullet Journal',
                textAlign: TextAlign.center,
                style: display(21, p.accent),
              ),
              Text('1.1.0', textAlign: TextAlign.center, style: caption),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Paper.of(context).accent,
      ),
    ),
  );

  Widget _row(IconData icon, String title, VoidCallback? onTap) => ListTile(
    contentPadding: EdgeInsets.zero,
    enabled: onTap != null,
    leading: Icon(icon, size: 21),
    trailing: Icon(
      LucideIcons.chevronRight,
      size: 17,
      color: Paper.of(context).sub,
    ),
    title: Text(title),
    onTap: onTap,
  );
}

class _Appearance extends StatelessWidget {
  const _Appearance(this.journal);
  final Journal journal;

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final (value, title, icon) in const [
              (null, '跟随系统', LucideIcons.smartphone),
              (false, '浅色', LucideIcons.sun),
              (true, '深色', LucideIcons.moon),
            ])
              Expanded(
                child: Semantics(
                  selected: journal.dark == value,
                  button: true,
                  child: Material(
                    color: journal.dark == value
                        ? p.accent
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => journal.setDark(value),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          children: [
                            Icon(
                              icon,
                              size: 21,
                              color: journal.dark == value ? p.onAccent : p.sub,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: journal.dark == value
                                    ? p.onAccent
                                    : p.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

void _guide(BuildContext context) {
  final p = Paper.of(context);
  sheet<void>(
    context,
    (_) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(context, '子弹笔记入门', size: 23),
        const SizedBox(height: 12),
        Text(
          '点日志底部的 ＋，选一种符号，写下一条。',
          style: TextStyle(color: p.sub, height: 1.6),
        ),
        const SizedBox(height: 12),
        for (final (icon, color, title, tip) in [
          (LucideIcons.square, p.accent, '任务', '写下要做的事。完成后轻点方框。'),
          (LucideIcons.circle, p.orange, '事件', '记一场约会，或一件发生过的事。'),
          (LucideIcons.minus, p.violet, '笔记', '随手记下灵感、摘录和感受。'),
          (LucideIcons.arrowRight, p.accent, '迁移', '长按未完成的任务，迁移到另一天。'),
          (LucideIcons.hash, p.gold, '标签', '输入 #读书，在索引里一起回看。'),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: color, size: 19),
            title: Text(title),
            subtitle: Text(tip, style: TextStyle(color: p.sub, height: 1.55)),
          ),
      ],
    ),
  );
}

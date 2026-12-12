import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'compose.dart';
import 'daily.dart';
import 'habits.dart';
import 'library.dart';
import 'model.dart';
import 'month.dart';
import 'settings.dart';
import 'style.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  const files = MethodChannel('folia/files');
  try {
    final path = await files.invokeMethod<String>('directory');
    if (path == null || path.isEmpty) throw const FileSystemException();
    final journal = Journal(directory: Directory(path));
    await journal.load();
    runApp(Folia(journal: journal));
  } catch (_) {
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: const Paper(false).theme(),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('暂时无法打开本地日志，请检查手机存储空间。'),
                  const SizedBox(height: 18),
                  FilledButton(onPressed: main, child: const Text('重新打开')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Folia extends StatelessWidget {
  final Journal journal;
  final String? bodyFont;
  const Folia({super.key, required this.journal, this.bodyFont});
  @override
  Widget build(BuildContext context) {
    final light = const Paper(false).theme(bodyFont: bodyFont);
    final dark = const Paper(true).theme(bodyFont: bodyFont);
    return ListenableBuilder(
      listenable: journal,
      builder: (context, _) => MaterialApp(
        title: 'Bullet Journal',
        debugShowCheckedModeBanner: false,
        theme: light,
        darkTheme: dark,
        themeMode: journal.dark == null
            ? ThemeMode.system
            : journal.dark!
            ? ThemeMode.dark
            : ThemeMode.light,
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Home(journal: journal),
      ),
    );
  }
}

class Home extends StatefulWidget {
  final Journal journal;
  const Home({super.key, required this.journal});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  int tab = 0;
  DateTime today = dayOnly(DateTime.now());
  late DateTime day = today;
  Journal get j => widget.journal;
  Timer? midnight;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock();
  }

  void _clock() {
    midnight?.cancel();
    final now = DateTime.now();
    final date = dayOnly(now);
    if (today != date) {
      setState(() {
        if (day == today) day = date;
        today = date;
      });
    }
    midnight = Timer(offsetDay(date, 1).difference(now), _clock);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _clock();
    } else {
      unawaited(j.flush());
    }
  }

  @override
  void dispose() {
    midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void go(DateTime d) {
    setState(() {
      day = dayOnly(d);
      tab = 0;
    });
  }

  void select(int dest) {
    if (dest == 0 && tab == 0) {
      go(today);
      return;
    }
    setState(() => tab = dest);
  }

  Future<void> add() async {
    HapticFeedback.selectionClick();
    if (tab == 2) {
      await openHabitEditor(context, j, today: today);
      return;
    }
    final date = await compose(context, j, tab == 3 ? today : day);
    if (date == null || !mounted) return;
    if (tab == 1) {
      setState(() => day = date);
    } else {
      go(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final screens = <Widget>[
      Daily(
        journal: j,
        day: day,
        today: today,
        go: go,
        search: () => openLibrary(context, j, go),
        review: () => openLibrary(context, j, go, filter: Collection.previous),
      ),
      MonthPage(
        journal: j,
        day: day,
        today: today,
        select: (d) => setState(() => day = d),
        go: go,
      ),
      HabitPage(journal: j, today: today),
      LibraryPage(journal: j, today: today, go: go),
    ];
    final ui = p.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ui.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: p.bg,
        systemNavigationBarIconBrightness: p.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: PopScope(
        canPop: tab == 0 && day == today,
        onPopInvokedWithResult: (popped, result) {
          if (!popped) go(today);
        },
        child: Scaffold(
          body: SafeArea(
            top: false,
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  children: [
                    if (j.problem != null)
                      SafeArea(
                        bottom: false,
                        child: Material(
                          color: p.card,
                          child: ListTile(
                            onTap: () => openSettings(context, j),
                            leading: Icon(
                              LucideIcons.triangleAlert,
                              color: p.orange,
                            ),
                            title: Text(
                              j.problem!,
                              style: TextStyle(color: p.ink, fontSize: 13),
                            ),
                            trailing: const Icon(LucideIcons.chevronRight),
                          ),
                        ),
                      ),
                    Expanded(
                      child: tab == 0
                          ? ColoredBox(
                              color: p.sky,
                              child: SafeArea(
                                bottom: false,
                                child: Material(
                                  color: p.bg,
                                  child: screens.first,
                                ),
                              ),
                            )
                          : screens[tab],
                    ),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: _Navigation(tab: tab, change: select, add: add),
        ),
      ),
    );
  }
}

class _Navigation extends StatelessWidget {
  final int tab;
  final ValueChanged<int> change;
  final VoidCallback add;
  const _Navigation({
    required this.tab,
    required this.change,
    required this.add,
  });
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    const items = [
      (LucideIcons.bookOpen, '日志'),
      (LucideIcons.calendarDays, '月历'),
      (LucideIcons.sprout, '习惯'),
      (LucideIcons.libraryBig, '索引'),
    ];
    Widget item(int i) {
      final active = i == tab;
      final color = active ? p.green : p.sub;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: InkWell(
            onTap: () => change(i),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(items[i].$1, size: 22, color: color),
                  const SizedBox(height: 4),
                  Text(
                    items[i].$2,
                    style: TextStyle(
                      color: color,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.bg,
        border: Border(top: BorderSide(color: p.line, width: .9)),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              child: Row(
                children: [
                  item(0),
                  item(1),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Tooltip(
                      message: tab == 2 ? '新建习惯' : '快速记录',
                      child: Material(
                        color: p.green,
                        elevation: p.dark ? 0 : 3,
                        shadowColor: p.green.withValues(alpha: .36),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: add,
                          child: SizedBox.square(
                            dimension: 54,
                            child: Icon(
                              LucideIcons.plus,
                              size: 29,
                              color: p.onGreen,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  item(2),
                  item(3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
export 'package:flutter/material.dart';
export 'package:lucide_icons_flutter/lucide_icons.dart';

class Paper {
  final bool dark;
  const Paper(this.dark);
  factory Paper.of(BuildContext context) =>
      Paper(Theme.of(context).brightness == Brightness.dark);
  Color get bg => dark ? const Color(0xff14211e) : const Color(0xfffffdf8);
  Color get sky => dark ? const Color(0xff142823) : const Color(0xfff9efda);
  Color get ink => dark ? const Color(0xfff3f2e8) : const Color(0xff20362d);
  Color get sub => dark ? const Color(0xffa7b8af) : const Color(0xff66736c);
  Color get line => dark ? const Color(0xff30423c) : const Color(0xffe9e7dc);
  Color get green => dark ? const Color(0xff9dd7b2) : const Color(0xff19654f);
  Color get soft => dark ? const Color(0xff293f35) : const Color(0xffe5efdf);
  Color get card => dark ? const Color(0xff1c2d28) : const Color(0xfff6f4eb);
  Color get orange => dark ? const Color(0xffffac76) : const Color(0xffbd572a);
  Color get gold => dark ? const Color(0xffefc676) : const Color(0xffae741f);
  Color get violet => dark ? const Color(0xffc5b0eb) : const Color(0xff80649b);
  Color get onGreen => dark ? const Color(0xff102d21) : Colors.white;
  ThemeData theme({String? bodyFont}) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: green,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          surface: bg,
          primary: green,
          onPrimary: onGreen,
          onSurface: ink,
          onSurfaceVariant: sub,
          outlineVariant: line,
          secondaryContainer: soft,
        );
    final t = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: bodyFont,
    );
    return t.copyWith(
      textTheme: t.textTheme.apply(bodyColor: ink, displayColor: ink),
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      dividerColor: line,
      dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
      iconTheme: IconThemeData(size: 21, color: ink),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(52, 48),
          textStyle: TextStyle(
            fontFamily: bodyFont,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(iconColor: ink, textColor: ink),
      inputDecorationTheme: InputDecorationTheme(
        fillColor: card,
        filled: true,
        hintStyle: TextStyle(color: sub),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

TextStyle display(double size, Color color, {int weight = 540}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: size,
  letterSpacing: -size * .04,
  height: 1.15,
  color: color,
  fontVariations: [
    FontVariation('wght', weight.toDouble()),
    FontVariation('opsz', size.clamp(14, 90).toDouble()),
  ],
);
TextStyle song(double size, Color color) => TextStyle(
  fontSize: size,
  color: color,
  fontFamily: 'Song',
  fontVariations: const [FontVariation('wght', 720)],
  height: 1.42,
  letterSpacing: .4,
);

Widget heading(BuildContext context, String title, {double size = 30}) {
  final p = Paper.of(context);
  return Stack(
    children: [
      Positioned(
        left: 0,
        bottom: 2,
        child: Transform.rotate(
          angle: -.04,
          child: Container(
            height: size * .26,
            width: size * 1.95,
            decoration: BoxDecoration(
              color: p.dark ? const Color(0xff465838) : const Color(0xfff9dfa5),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ),
      Text(title, style: song(size, p.ink)),
    ],
  );
}

const week = '一二三四五六日';
String weekday(DateTime day) => '星期${week[day.weekday - 1]}';
String dateText(DateTime d) => '${d.month}月${d.day}日';
String fullDate(DateTime d) => '${d.year}年${dateText(d)}';
String digits(int value) => value.toString().padLeft(2, '0');
String clock(int minute) => '${digits(minute ~/ 60)}:${digits(minute % 60)}';
bool same(DateTime a, DateTime b) => DateUtils.isSameDay(a, b);
DateTime firstWeekday(DateTime day, bool sunday) => DateTime(
  day.year,
  day.month,
  day.day - (day.weekday - (sunday ? 0 : 1)) % 7,
);

void notifyUser(BuildContext context, String message, {VoidCallback? undo}) {
  final p = Paper.of(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 4),
      behavior: SnackBarBehavior.floating,
      content: Text(message),
      backgroundColor: p.ink,
      action: undo == null
          ? null
          : SnackBarAction(
              textColor: p.dark
                  ? const Color(0xff195748)
                  : const Color(0xffbdebc1),
              label: '撤销',
              onPressed: undo,
            ),
    ),
  );
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String detail,
  String action,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(detail),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                action,
                style: TextStyle(color: Paper.of(ctx).orange),
              ),
            ),
          ],
        ),
      ) ??
      false;
}

class Sheet extends StatelessWidget {
  final Widget child;
  const Sheet({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(21, 10, 21, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> sheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool dismissible = true,
}) => showModalBottomSheet<T>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  isDismissible: dismissible,
  enableDrag: dismissible,
  showDragHandle: false,
  builder: (ctx) => Sheet(child: builder(ctx)),
);

Future<DateTime?> pickDay(BuildContext context, DateTime day) => showDatePicker(
  context: context,
  initialDate: day,
  firstDate: DateTime(1),
  lastDate: DateTime(9999, 12, 31),
  helpText: '选择日期',
);

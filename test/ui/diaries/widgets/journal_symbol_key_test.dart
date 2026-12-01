import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:node_diary/l10n/app_localizations.dart';
import 'package:node_diary/ui/diaries/widgets/diaries_empty_state.dart';

import '../../../support/expressive_test_theme.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'symbol key is readable at narrow and large sizes in ${brightness.name}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 780);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        const locale = Locale('ru');
        final l10n = lookupAppLocalizations(locale);
        for (final scale in [1.0, 2.0]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: expressiveTestTheme(brightness),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: locale,
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: const Scaffold(
                    body: SingleChildScrollView(child: DiariesEmptyState()),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text(l10n.journalSymbolKey), findsOneWidget);
          expect(find.text(l10n.autoT0154), findsOneWidget);
          final task = tester.getCenter(find.text(l10n.bulletLegendTasks));
          final event = tester.getCenter(find.text(l10n.bulletLegendEvents));
          if (scale == 1) {
            expect(task.dy, event.dy);
          } else {
            expect(task.dy, lessThan(event.dy));
          }
        }
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:node_diary/app/theme/theme.dart';
import 'package:node_diary/core/services/settings_service.dart';
import 'package:node_diary/ui/app_surface/widgets/app_page_backdrop.dart';
import 'package:node_diary/ui/diaries/widgets/journal_paper.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('dot grid yields to a custom paper in ${brightness.name}', (
      tester,
    ) async {
      final theme = buildSeededAppTheme(
        const Color(SettingsService.defaultThemeSeedColorValue),
        brightness,
      );
      final ink = theme.colorScheme.onSurface.computeLuminance();
      final paper = theme.colorScheme.surface.computeLuminance();
      final ratio = ink > paper
          ? (ink + .05) / (paper + .05)
          : (paper + .05) / (ink + .05);
      expect(ratio, greaterThan(7.0));
      Future<void> draw({required bool custom}) => tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: AppPageBackdropScope(
            backdrop: AppPageBackdrop.plain(
              theme.colorScheme,
              wantsBackground: custom,
            ),
            child: const JournalPaper(),
          ),
        ),
      );
      final grid = find.descendant(
        of: find.byType(JournalPaper),
        matching: find.byType(CustomPaint),
      );
      await draw(custom: false);
      expect(grid, findsOneWidget);
      await draw(custom: true);
      expect(grid, findsNothing);
    });
  }
}

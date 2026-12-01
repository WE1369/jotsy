import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_surface/widgets/app_page_backdrop.dart';

/// Lists the recorded pages beneath the opening spread.
class JournalEntriesHeading extends StatelessWidget {
  const JournalEntriesHeading({super.key});

  @override
  Widget build(BuildContext context) =>
      JournalSectionHeading(label: context.l10n.journalEntryIndex);
}

/// A printed heading and a fine rule shared by the index and its symbol key.
class JournalSectionHeading extends StatelessWidget {
  const JournalSectionHeading({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = AppPageBackdrop.onBackgroundTextStyle(
      context,
      theme.textTheme.titleMedium?.copyWith(
        color: theme.colorScheme.onSurface,
        fontWeight: FontWeight.w700,
        letterSpacing: .6,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * .85),
              child: Semantics(header: true, child: Text(label, style: ink)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Divider(
                height: 1,
                color: theme.colorScheme.outlineVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../app_surface/widgets/app_page_backdrop.dart';

class JournalSectionHeading extends StatelessWidget {
  const JournalSectionHeading({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: AppPageBackdrop.onBackgroundTextStyle(
            context,
            theme.textTheme.titleLarge?.copyWith(
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

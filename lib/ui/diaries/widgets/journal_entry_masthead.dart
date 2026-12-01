import 'package:flutter/material.dart';

import '../../app_surface/widgets/app_page_backdrop.dart';
import '../../widgets/expressive_image_frame.dart';
import '../../widgets/long_image/long_image_policy.dart';
import '../../widgets/width_layout_builder.dart';

/// 新建页的纸本页眉。标题编辑器保持同一棵子树；空间不足时把藏书票移到
/// 日期上方，给用户的标题、输入法和无障碍字号留出完整一行。
class JournalEntryMasthead extends StatelessWidget {
  const JournalEntryMasthead({
    super.key,
    required this.label,
    required this.titleField,
  });

  final String label;
  final Widget titleField;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backdrop = AppPageBackdrop.of(context);
    final dark = theme.brightness == Brightness.dark;
    final vermilion = dark ? const Color(0xFFE4AF93) : const Color(0xFF914C37);
    final pine = dark ? const Color(0xFFB6CCBE) : const Color(0xFF244F49);
    final labelStyle = AppPageBackdrop.onBackgroundTextStyle(
      context,
      theme.textTheme.labelLarge?.copyWith(
        color: pine,
        letterSpacing: .8,
        fontWeight: FontWeight.w700,
      ),
    );
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;

    return WidthLayoutBuilder(
      builder: (context, width) {
        final stamp = !backdrop.wantsBackground;
        final stacked = width < 330 * textScale;
        final stampHeight = stacked ? 54.0 : 85.0;
        final stampWidth = stampHeight * .72;
        final stampSpace = stamp ? stampWidth + 15 : 0.0;

        return Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 27,
                    height: 3,
                    child: ColoredBox(color: vermilion),
                  ),
                  Expanded(
                    child: SizedBox(height: 1, child: ColoredBox(color: pine)),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: stamp && !stacked ? stampHeight + 3 : 0,
                  ),
                  child: Stack(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: stampSpace,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: stamp && stacked
                                    ? stampHeight + 5
                                    : 28,
                              ),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  label,
                                  style: labelStyle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: stacked ? 0 : stampSpace,
                            ),
                            child: titleField,
                          ),
                        ],
                      ),
                      if (stamp)
                        PositionedDirectional(
                          top: 2,
                          end: 3,
                          child: ExcludeSemantics(
                            child: IgnorePointer(
                              child: _BotanicalStamp(
                                width: stampWidth,
                                height: stampHeight,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Divider(
                height: 1,
                thickness: .7,
                color: pine.withValues(alpha: .72),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BotanicalStamp extends StatelessWidget {
  const _BotanicalStamp({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final pixels = MediaQuery.devicePixelRatioOf(context);
    return Transform.rotate(
      angle: .055,
      child: ClipPath(
        clipper: const _PostageEdge(),
        child: ColoredBox(
          // 套色版画印在浅色邮票纸上，夜间保留纸票与插画的原色关系。
          color: const Color(0xFFE9E5D5),
          child: SizedBox(
            width: width,
            height: height,
            child: Padding(
              padding: const EdgeInsets.all(4.5),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0x66717C59),
                    width: .65,
                  ),
                ),
                child: Image(
                  image: boundedImageProvider(
                    const AssetImage('assets/art/journal_botanical.webp'),
                    width: (width * pixels).ceil(),
                    height: (height * pixels).ceil(),
                  ),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  frameBuilder: expressiveImageFrameBuilder,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PostageEdge extends CustomClipper<Path> {
  const _PostageEdge();

  @override
  Path getClip(Size size) {
    final sheet = Path()..addRect(Offset.zero & size);
    final holes = Path();
    final across = (size.width / 6).round();
    final down = (size.height / 6).round();
    for (var i = 0; i < across; i++) {
      final x = size.width * (i + .5) / across;
      holes
        ..addOval(Rect.fromCircle(center: Offset(x, 0), radius: 1.45))
        ..addOval(
          Rect.fromCircle(center: Offset(x, size.height), radius: 1.45),
        );
    }
    for (var i = 0; i < down; i++) {
      final y = size.height * (i + .5) / down;
      holes
        ..addOval(Rect.fromCircle(center: Offset(0, y), radius: 1.45))
        ..addOval(Rect.fromCircle(center: Offset(size.width, y), radius: 1.45));
    }
    return Path.combine(PathOperation.difference, sheet, holes);
  }

  @override
  bool shouldReclip(_PostageEdge oldClipper) => false;
}

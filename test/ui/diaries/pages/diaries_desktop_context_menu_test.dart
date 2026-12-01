import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:node_diary/ui/widgets/list_make_room.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:node_diary/core/database/app_database.dart';
import 'package:node_diary/core/services/app_features.dart';
import 'package:node_diary/ui/diaries/widgets/diary_card/diary_card_context_menu.dart';
import 'package:node_diary/ui/diaries/widgets/diary_card/journal_index_row.dart';
import 'package:node_diary/ui/diaries/widgets/diary_swipe_action_item.dart';
import 'package:node_diary/ui/widgets/expressive_menu/expressive_menu.dart';
import 'package:node_diary/ui/widgets/expressive_menu/expressive_menu_panel.dart';

import 'diaries_wide_test_support.dart';

/// 桌面上日记卡片的右键菜单：右键在指针处打开、项目齐全、置顶走数据库写入；
/// 手机上没有右键菜单。
List<DiaryWithTags> _diaries(String prefix, int count, {DateTime? unlockAt}) =>
    <DiaryWithTags>[
      for (var index = 0; index < count; index++)
        wideDiary(prefix, index, unlockAt: index == 0 ? unlockAt : null),
    ];

Future<void> _rightClick(WidgetTester tester, Finder finder) async {
  await tester.tap(
    finder,
    buttons: kSecondaryMouseButton,
    kind: PointerDeviceKind.mouse,
  );
  await tester.pumpAndSettle();
}

const List<String> _allItems = <String>[
  'Edit',
  'Pin',
  'Add to notebook…',
  'Archive',
  'Delete',
];

void main() {
  testWidgets('right-clicking a card opens the menu and pin pins it', (
    tester,
  ) async {
    final store = await pumpWideDiariesPage(
      tester,
      size: const Size(1280, 800),
      diaries: _diaries('menu', 3),
    );

    await _rightClick(tester, wideCard('menu title 1'));
    for (final label in _allItems) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // 菜单贴住实际点击点，写满上半屏的手帐页会让菜单改向上弹出。
    final cardCenter = tester.getCenter(wideCard('menu title 1'));
    final menu = tester.getRect(find.byType(ExpressiveMenuPanel));
    expect(menu.left, moreOrLessEquals(cardCenter.dx, epsilon: 0.01));
    expect(
      cardCenter.dy,
      anyOf(
        moreOrLessEquals(menu.top, epsilon: 0.01),
        moreOrLessEquals(menu.bottom, epsilon: 0.01),
      ),
    );

    await tester.tap(find.text('Pin'));
    await tester.pumpAndSettle();
    expect(store.pinned, <String>{'menu-1'});
    expect(find.byType(ExpressiveMenuItem), findsNothing);

    await unmountWideDiariesPage(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('a sealed time capsule has no edit item', (tester) async {
    await pumpWideDiariesPage(
      tester,
      size: const Size(1280, 800),
      diaries: _diaries('capsule', 2, unlockAt: DateTime(2099)),
    );

    await _rightClick(tester, wideListCards.first);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Pin'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    await unmountWideDiariesPage(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('delete from the menu confirms, deletes and offers undo', (
    tester,
  ) async {
    final store = await pumpWideDiariesPage(
      tester,
      size: const Size(1280, 800),
      diaries: _diaries('menudel', 3),
    );

    await _rightClick(tester, wideCard('menudel title 2'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    expect(store.deleted, <String>{'menudel-2'});

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.restored, <String>{'menudel-2'});

    await unmountWideDiariesPage(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('the context-menu key opens the menu on the focused card', (
    tester,
  ) async {
    await pumpWideDiariesPage(
      tester,
      size: const Size(1280, 800),
      diaries: _diaries('menukey', 2),
    );

    // 卡片 InkWell 自己的焦点（相当于 Tab 移到卡片上）。
    final cardFocus = find
        .descendant(
          of: find
              .descendant(
                of: wideCard('menukey title 0'),
                matching: find.byType(InkWell),
              )
              .first,
          matching: find.byType(Focus),
        )
        .first;
    // ignore: avoid_dynamic_calls
    ((tester.state(cardFocus) as dynamic).focusNode as FocusNode)
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(Focus.of(tester.element(find.text('Edit'))).hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ExpressiveMenuItem), findsNothing);

    await unmountWideDiariesPage(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('phones have no card context menu', (tester) async {
    await pumpWideDiariesPage(
      tester,
      size: const Size(400, 800),
      diaries: _diaries('phone', 2),
    );
    expect(find.byType(DiaryCardContextMenu), findsNothing);
    await unmountWideDiariesPage(tester);
  });

  testWidgets('desktop cards have no swipe-to-archive', (tester) async {
    await pumpWideDiariesPage(
      tester,
      size: const Size(800, 800),
      diaries: _diaries('noswipe', 2),
      preferences: wideListLayoutPreferences,
    );
    expect(find.byType(DiarySwipeActionItem), findsNothing);
    await unmountWideDiariesPage(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('android opens the dated index with swipe-to-archive', (
    tester,
  ) async {
    await pumpWideDiariesPage(
      tester,
      size: const Size(400, 800),
      diaries: _diaries('swipe', 2),
    );
    expect(find.byType(JournalIndexRow), findsNWidgets(2));
    expect(find.byType(DiarySwipeActionItem), findsNWidgets(2));
    await unmountWideDiariesPage(tester);
  });

  testWidgets('a saved waterfall layout has no swipe-to-archive', (
    tester,
  ) async {
    // 切换过瀑布流的用户仍能横向滑动切换 Tab。
    await pumpWideDiariesPage(
      tester,
      size: const Size(400, 800),
      diaries: _diaries('waterfall', 2),
      preferences: const {'app.settings.diary_layout_mode': 'waterfall'},
    );
    expect(find.byType(MakeRoomSliverMasonryGrid), findsOneWidget);
    expect(find.byType(JournalIndexRow), findsNothing);
    expect(wideListCards, findsNWidgets(2));
    expect(find.byType(DiarySwipeActionItem), findsNothing);
    await unmountWideDiariesPage(tester);
  });

  testWidgets('turning swipe-to-archive off in features removes the swipe', (
    tester,
  ) async {
    await pumpWideDiariesPage(
      tester,
      size: const Size(400, 800),
      diaries: _diaries('swipeoff', 2),
      preferences: <String, Object>{
        ...wideListLayoutPreferences,
        'app.settings.app_features': const AppFeatures(
          swipeArchive: false,
        ).encode(),
      },
    );
    expect(wideListCards, findsNWidgets(2));
    expect(find.byType(DiarySwipeActionItem), findsNothing);
    await unmountWideDiariesPage(tester);
  });
}

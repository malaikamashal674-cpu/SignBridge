import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signbridge/utils/responsive_layout.dart';

void main() {
  group('AppLayoutInfo', () {
    test('detects split screen in narrow landscape', () {
      const layout = AppLayoutInfo(
        size: Size(520, 360),
        orientation: Orientation.landscape,
      );

      expect(layout.isSplitScreen, isTrue);
      expect(layout.isLandscape, isTrue);
    });

    test('detects side-by-side conversation in wide landscape', () {
      const layout = AppLayoutInfo(
        size: Size(840, 400),
        orientation: Orientation.landscape,
      );

      expect(layout.useConversationSideBySide, isTrue);
      expect(layout.isSplitScreen, isFalse);
    });

    test('detects compact height scroll mode in solo layout', () {
      const layout = AppLayoutInfo(
        size: Size(360, 520),
        orientation: Orientation.portrait,
      );

      expect(layout.isCompactHeight, isTrue);
      expect(layout.useConversationScroll(soloMode: true), isTrue);
      expect(layout.useConversationScroll(soloMode: false), isFalse);
    });

    test('table mode uses equal halves layout flag', () {
      const layout = AppLayoutInfo(
        size: Size(390, 844),
        orientation: Orientation.portrait,
      );

      expect(layout.useTableModeLayout(true), isTrue);
      expect(layout.useTableModeLayout(false), isFalse);
    });

    test('table zone gives transcript the most space', () {
      const zones = ConversationZoneFlex(deaf: 4, transcript: 6, hearing: 3);
      expect(zones.transcript, greaterThan(zones.deaf));
      expect(zones.transcript, greaterThan(zones.hearing));
    });

    test('keyboard open keeps hearing compact', () {
      final zones = ConversationZoneFlex.table(keyboardOpen: true);
      expect(zones.hearing, lessThanOrEqualTo(zones.transcript));
    });

    test('tight bottom nav on narrow phones', () {
      const layout = AppLayoutInfo(
        size: Size(320, 640),
        orientation: Orientation.portrait,
      );

      expect(layout.isTightBottomNav, isTrue);
    });

    test('reduces caption size when compact', () {
      const compact = AppLayoutInfo(
        size: Size(360, 520),
        orientation: Orientation.portrait,
      );
      const regular = AppLayoutInfo(
        size: Size(390, 844),
        orientation: Orientation.portrait,
      );

      expect(
        compact.conversationCaptionSize(false),
        lessThan(regular.conversationCaptionSize(false)),
      );
    });
  });
}

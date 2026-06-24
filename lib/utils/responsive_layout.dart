import 'package:flutter/material.dart';

/// Shared breakpoints for phone, split-screen, and landscape layouts.
class AppBreakpoints {
  static const double compactWidth = 360;
  static const double compactHeight = 560;
  static const double splitScreenWidth = 600;
  static const double conversationSideBySideWidth = 680;
}

class AppLayoutInfo {
  final Size size;
  final Orientation orientation;
  final double textScale;

  const AppLayoutInfo({
    required this.size,
    required this.orientation,
    this.textScale = 1,
  });

  factory AppLayoutInfo.of(BuildContext context) {
    final media = MediaQuery.of(context);
    return AppLayoutInfo(
      size: media.size,
      orientation: media.orientation,
      textScale: media.textScaler.scale(1),
    );
  }

  factory AppLayoutInfo.fromConstraints(
    BoxConstraints constraints,
    Orientation orientation, {
    double textScale = 1,
  }) {
    return AppLayoutInfo(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      orientation: orientation,
      textScale: textScale,
    );
  }

  double get shortestSide => size.shortestSide;
  double get longestSide => size.longestSide;

  bool get isLandscape => orientation == Orientation.landscape;
  bool get isPortrait => orientation == Orientation.portrait;

  bool get isCompactWidth => size.width < AppBreakpoints.compactWidth;
  bool get isCompactHeight => size.height < AppBreakpoints.compactHeight;

  /// Multi-window or very narrow width (split screen).
  bool get isSplitScreen =>
      size.width < AppBreakpoints.splitScreenWidth &&
      (isLandscape || isCompactHeight);

  bool get isTightBottomNav => size.width < 380;

  bool get useConversationSideBySide =>
      size.width >= AppBreakpoints.conversationSideBySideWidth && isLandscape;

  bool useConversationScroll({required bool soloMode}) =>
      soloMode && (isSplitScreen || isCompactHeight || textScale > 1.2);

  double conversationCaptionSize(bool sideBySide) {
    if (isCompactHeight || isSplitScreen) return 24;
    if (sideBySide) return 28;
    return 32;
  }

  bool useTableModeLayout(bool mirrorBottom) =>
      mirrorBottom && isPortrait && !useConversationSideBySide;
}

/// Vertical space split for Conversation Mode (deaf / transcript / hearing).
class ConversationZoneFlex {
  final int deaf;
  final int transcript;
  final int hearing;

  const ConversationZoneFlex({
    required this.deaf,
    required this.transcript,
    required this.hearing,
  });

  factory ConversationZoneFlex.table({required bool keyboardOpen}) {
    if (keyboardOpen) {
      return const ConversationZoneFlex(deaf: 2, transcript: 5, hearing: 3);
    }
    // Transcript gets the most room; hearing panel stays compact.
    return const ConversationZoneFlex(deaf: 4, transcript: 6, hearing: 3);
  }

  factory ConversationZoneFlex.solo({required bool keyboardOpen}) {
    if (keyboardOpen) {
      return const ConversationZoneFlex(deaf: 2, transcript: 5, hearing: 3);
    }
    return const ConversationZoneFlex(deaf: 4, transcript: 5, hearing: 3);
  }
}

/// Clamps system text scaling so layouts stay usable during testing/accessibility.
Widget clampAppTextScale(Widget child) {
  return Builder(
    builder: (context) {
      final scaler = MediaQuery.textScalerOf(context);
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: scaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.25),
        ),
        child: child,
      );
    },
  );
}

/// Wraps content so it scrolls when vertical space is limited (split screen / landscape).
class AdaptiveScrollBody extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool scrollWhenCompact;

  const AdaptiveScrollBody({
    super.key,
    required this.child,
    this.padding,
    this.scrollWhenCompact = true,
  });

  @override
  Widget build(BuildContext context) {
    final layout = AppLayoutInfo.of(context);
    final needsScroll = scrollWhenCompact &&
        (layout.isCompactHeight || layout.isSplitScreen || layout.isLandscape);

    if (!needsScroll) {
      return Padding(padding: padding ?? EdgeInsets.zero, child: child);
    }

    return SingleChildScrollView(
      padding: padding,
      child: child,
    );
  }
}

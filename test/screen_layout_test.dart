import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signbridge/main_shell.dart';
import 'package:signbridge/screens/conversation_mode_screen.dart';
import 'package:signbridge/screens/home_screen.dart';
import 'package:signbridge/screens/login_screen.dart';
import 'package:signbridge/utils/responsive_layout.dart';

Future<void> _pumpSized(
  WidgetTester tester,
  Size logicalSize,
  Widget home,
) async {
  tester.view.physicalSize = logicalSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => clampAppTextScale(child ?? const SizedBox()),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpWithInsets(
  WidgetTester tester,
  Size logicalSize,
  Widget home, {
  EdgeInsets viewInsets = EdgeInsets.zero,
}) async {
  tester.view.physicalSize = logicalSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: logicalSize,
        viewInsets: viewInsets,
      ),
      child: MaterialApp(
        builder: (context, child) =>
            clampAppTextScale(child ?? const SizedBox()),
        home: home,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('layout smoke tests', () {
    testWidgets('HomeScreen renders without overflow on phone portrait',
        (tester) async {
      await _pumpSized(
        tester,
        const Size(390, 844),
        HomeScreen(onTabChange: (_) {}),
      );

      expect(find.text('SignBridge'), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen renders without overflow on small portrait',
        (tester) async {
      await _pumpSized(
        tester,
        const Size(320, 568),
        HomeScreen(onTabChange: (_) {}),
      );

      expect(find.text('SignBridge'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen renders without overflow in landscape',
        (tester) async {
      await _pumpSized(
        tester,
        const Size(844, 390),
        HomeScreen(onTabChange: (_) {}),
      );

      expect(find.text('SignBridge'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen renders without overflow in split-screen width',
        (tester) async {
      await _pumpSized(
        tester,
        const Size(360, 640),
        HomeScreen(onTabChange: (_) {}),
      );

      expect(find.text('Conversation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MainShell hides bottom nav labels on narrow width',
        (tester) async {
      await _pumpSized(
        tester,
        const Size(320, 640),
        const MainShell(),
      );

      expect(find.text('Home'), findsNothing);
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MainShell shows bottom nav labels on regular width',
        (tester) async {
      await _pumpSized(
        tester,
        const Size(390, 844),
        const MainShell(),
      );

      expect(find.text('Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LoginScreen scrolls on short landscape without overflow',
        (tester) async {
      await _pumpSized(
        tester,
        const Size(844, 360),
        const LoginScreen(),
      );

      expect(find.text('Welcome back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ConversationMode table mode has no overflow on phone',
        (tester) async {
      await _pumpWithInsets(
        tester,
        const Size(390, 844),
        const ConversationModeScreen(),
      );

      expect(find.text('Table'), findsOneWidget);
      expect(find.text('Conversation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ConversationMode table mode survives keyboard inset',
        (tester) async {
      await _pumpWithInsets(
        tester,
        const Size(390, 844),
        const ConversationModeScreen(),
        viewInsets: const EdgeInsets.only(bottom: 280),
      );

      expect(find.text('Hearing'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ConversationMode solo mode on compact height',
        (tester) async {
      await _pumpWithInsets(
        tester,
        const Size(360, 520),
        const ConversationModeScreen(),
      );

      await tester.tap(find.text('Table'));
      await tester.pump();

      expect(find.text('Solo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

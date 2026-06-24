import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signbridge/screens/login_screen.dart';
import 'package:signbridge/utils/responsive_layout.dart';

Future<void> _pumpLogin(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => clampAppTextScale(child ?? const SizedBox()),
      home: const LoginScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Login screen shows SignBridge branding', (tester) async {
    await _pumpLogin(tester, const Size(390, 844));

    expect(find.text('SignBridge'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });
}

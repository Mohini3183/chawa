import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chawa/features/auth/screens/onboarding_screen.dart';
import 'package:chawa/app/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget createTestWidget({required bool isDark}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const OnboardingScreen(),
    );
  }

  group('OnboardingScreen - Overflow and Layout Resilience Tests', () {
    testWidgets('Does not throw RenderFlex overflow on transient microscopic constraints (1.6x1.6)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1.6, 1.6));

      await tester.pumpWidget(createTestWidget(isDark: false));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('Renders properly without overflow on compact viewports (397x500)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(397, 500));

      await tester.pumpWidget(createTestWidget(isDark: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('Renders and navigates slides on standard viewports (390x844)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(createTestWidget(isDark: false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      // Tap Next to advance
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(tester.takeException(), isNull);
      expect(find.text('Back'), findsOneWidget);
    });
  });
}

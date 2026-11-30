import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chawa/app/theme/app_gradients.dart';
import 'package:chawa/core/widgets/chawa_ambient_background.dart';

void main() {
  group('AppGradients - Mathematical Color and Stop Length Invariant Tests', () {
    void verifyGradient(Gradient gradient, String name) {
      if (gradient is RadialGradient) {
        if (gradient.stops != null) {
          expect(
            gradient.colors.length,
            equals(gradient.stops!.length),
            reason: '$name has colors length ${gradient.colors.length} but stops length ${gradient.stops!.length}',
          );
        }
      } else if (gradient is LinearGradient) {
        if (gradient.stops != null) {
          expect(
            gradient.colors.length,
            equals(gradient.stops!.length),
            reason: '$name has colors length ${gradient.colors.length} but stops length ${gradient.stops!.length}',
          );
        }
      }
    }

    for (final isDark in [true, false]) {
      final mode = isDark ? 'DarkMode' : 'LightMode';

      test('ambientEmerald colors and stops match in $mode', () {
        verifyGradient(AppGradients.ambientEmerald(isDark: isDark), 'ambientEmerald ($mode)');
      });

      test('ambientIndigo colors and stops match in $mode', () {
        verifyGradient(AppGradients.ambientIndigo(isDark: isDark), 'ambientIndigo ($mode)');
      });

      test('ambientSunset colors and stops match in $mode', () {
        verifyGradient(AppGradients.ambientSunset(isDark: isDark), 'ambientSunset ($mode)');
      });

      test('ambientNeutral colors and stops match in $mode', () {
        verifyGradient(AppGradients.ambientNeutral(isDark: isDark), 'ambientNeutral ($mode)');
      });

      test('orbEmerald colors and stops match in $mode', () {
        verifyGradient(AppGradients.orbEmerald(isDark: isDark), 'orbEmerald ($mode)');
      });

      test('orbIndigo colors and stops match in $mode', () {
        verifyGradient(AppGradients.orbIndigo(isDark: isDark), 'orbIndigo ($mode)');
      });

      test('orbSunset colors and stops match in $mode', () {
        verifyGradient(AppGradients.orbSunset(isDark: isDark), 'orbSunset ($mode)');
      });

      test('orbCyan colors and stops match in $mode', () {
        verifyGradient(AppGradients.orbCyan(isDark: isDark), 'orbCyan ($mode)');
      });
    }

    test('All static linear gradients have valid configurations', () {
      verifyGradient(AppGradients.cardSurfaceDark, 'cardSurfaceDark');
      verifyGradient(AppGradients.cardSurfaceLight, 'cardSurfaceLight');
      verifyGradient(AppGradients.elevatedSurfaceDark, 'elevatedSurfaceDark');
      verifyGradient(AppGradients.elevatedSurfaceLight, 'elevatedSurfaceLight');
      verifyGradient(AppGradients.primaryButton, 'primaryButton');
      verifyGradient(AppGradients.emeraldButton, 'emeraldButton');
      verifyGradient(AppGradients.flashDealTimer, 'flashDealTimer');
      verifyGradient(AppGradients.aiBadgeGradient, 'aiBadgeGradient');
    });

    test('Specular borders are uniform and safe with borderRadius', () {
      final darkBorder = AppGradients.specularBorderDark();
      final lightBorder = AppGradients.specularBorderLight();

      expect(darkBorder.isUniform, isTrue, reason: 'Dark specular border must be uniform');
      expect(lightBorder.isUniform, isTrue, reason: 'Light specular border must be uniform');
    });
  });

  group('ChawaAmbientBackground - Widget Render Invariants (Light & Dark)', () {
    for (final isDark in [true, false]) {
      final mode = isDark ? 'DarkMode' : 'LightMode';

      for (final ambientType in ChawaAmbientType.values) {
        testWidgets('Renders ChawaAmbientBackground ($ambientType, $mode) without assertions', (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: isDark ? ThemeData.dark() : ThemeData.light(),
              home: Scaffold(
                body: ChawaAmbientBackground(
                  type: ambientType,
                  child: const Center(child: Text('Test Foreground')),
                ),
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.text('Test Foreground'), findsOneWidget);
        });
      }
    }
  });
}

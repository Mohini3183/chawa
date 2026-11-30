import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:chawa/app/router.dart';

void main() {
  test('Router constructs successfully without duplicate routes', () {
    final container = ProviderContainer();
    final router = container.read(routerProvider);

    // If there are duplicate routes, GoRouter constructor will throw an assertion error.
    // By successfully getting the router instance, we prove construction works.
    expect(router, isNotNull);
  });
}

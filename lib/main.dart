import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/bootstrap.dart';
import 'app/app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/repositories/cart_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Bootstrap.init();

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        cartRepositoryProvider.overrideWithValue(CartRepository(prefs)),
      ],
      child: const ChawaApp(),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Custom accent color palettes requested by client (Emerald, Blue, Violet, Gold).
enum ChawaAccentTheme {
  emerald(
    label: 'Emerald',
    primary: Color(0xFF008F6B),
    primaryLight: Color(0xFF34D399),
    primaryTint: Color(0xFFECFDF5),
    darkPrimarySurface: Color(0xFF064E3B),
  ),
  blue(
    label: 'Royal Blue',
    primary: Color(0xFF007AFF),
    primaryLight: Color(0xFF60A5FA),
    primaryTint: Color(0xFFEFF6FF),
    darkPrimarySurface: Color(0xFF1E3A8A),
  ),
  violet(
    label: 'Violet',
    primary: Color(0xFF6366F1),
    primaryLight: Color(0xFFA78BFA),
    primaryTint: Color(0xFFEEF2FF),
    darkPrimarySurface: Color(0xFF312E81),
  ),
  gold(
    label: 'Gold',
    primary: Color(0xFFD97706),
    primaryLight: Color(0xFFFBBF24),
    primaryTint: Color(0xFFFFFBEB),
    darkPrimarySurface: Color(0xFF78350F),
  );

  final String label;
  final Color primary;
  final Color primaryLight;
  final Color primaryTint;
  final Color darkPrimarySurface;

  const ChawaAccentTheme({
    required this.label,
    required this.primary,
    required this.primaryLight,
    required this.primaryTint,
    required this.darkPrimarySurface,
  });

  static ChawaAccentTheme fromName(String? name) {
    for (final val in ChawaAccentTheme.values) {
      if (val.name == name) return val;
    }
    return ChawaAccentTheme.emerald;
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const _themeKey = 'app_theme_mode';

  ThemeModeNotifier() : super(ThemeMode.system) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString(_themeKey);
    if (themeStr != null) {
      if (themeStr == 'light') {
        state = ThemeMode.light;
      } else if (themeStr == 'dark') {
        state = ThemeMode.dark;
      } else {
        state = ThemeMode.system;
      }
    }
  }

  Future<void> setTheme(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }
}

final accentThemeProvider =
    StateNotifierProvider<AccentThemeNotifier, ChawaAccentTheme>((ref) {
  return AccentThemeNotifier();
});

class AccentThemeNotifier extends StateNotifier<ChawaAccentTheme> {
  static const _accentKey = 'app_accent_theme';

  AccentThemeNotifier() : super(ChawaAccentTheme.emerald) {
    _loadAccent();
  }

  Future<void> _loadAccent() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_accentKey);
    if (saved != null) {
      state = ChawaAccentTheme.fromName(saved);
    }
  }

  Future<void> setAccent(ChawaAccentTheme accent) async {
    state = accent;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accentKey, accent.name);
  }
}

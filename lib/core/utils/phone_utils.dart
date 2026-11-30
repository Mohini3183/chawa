import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Phone number normalization and hashing for Bangladesh mobile numbers.
///
/// Supported input formats:
/// - 01712345678  (local)
/// - +8801712345678 (international)
/// - 8801712345678
/// - 880-1712345678
/// - +880 171 234 5678 (with spaces)
class PhoneUtils {
  PhoneUtils._();

  /// Bangladesh country code.
  static const String countryCode = '+880';

  /// Valid BD mobile operator prefixes after country code.
  static const List<String> _validPrefixes = [
    '13',
    '14',
    '15',
    '16',
    '17',
    '18',
    '19',
  ];

  /// Normalize a Bangladesh phone number to +880XXXXXXXXXX format (13 chars).
  /// Returns null if the number is invalid.
  static String? normalize(String? input) {
    if (input == null || input.trim().isEmpty) return null;

    // Remove all non-digit characters except leading +
    String cleaned = input.trim();
    final hasPlus = cleaned.startsWith('+');
    cleaned = cleaned.replaceAll(RegExp(r'[^\d]'), '');

    // Handle different formats
    if (cleaned.startsWith('880') && cleaned.length == 13) {
      // Already international without +
    } else if (cleaned.startsWith('0') && cleaned.length == 11) {
      // Local format: 0XXXXXXXXXX -> 880XXXXXXXXXX
      cleaned = '880${cleaned.substring(1)}';
    } else if (hasPlus && cleaned.startsWith('880') && cleaned.length == 13) {
      // +880XXXXXXXXXX (plus was stripped)
    } else if (cleaned.length == 10 && !cleaned.startsWith('0')) {
      // Missing leading 0: XXXXXXXXXX -> 880XXXXXXXXXX
      cleaned = '880$cleaned';
    } else {
      return null;
    }

    // Validate length
    if (cleaned.length != 13) return null;

    // Validate operator prefix (first 2 digits after 880)
    final operatorPrefix = cleaned.substring(3, 5);
    if (!_validPrefixes.contains(operatorPrefix)) return null;

    return '+$cleaned';
  }

  /// Format for display: +880 1712-345678
  static String formatDisplay(String normalized) {
    if (normalized.length != 14) return normalized; // +880XXXXXXXXXX
    final digits = normalized.substring(1); // 880XXXXXXXXXX
    return '+${digits.substring(0, 3)} ${digits.substring(3, 7)}-${digits.substring(7)}';
  }

  /// Generate a SHA256 hash of the normalized phone number for alias lookup.
  static String hashPhone(String normalizedPhone) {
    final bytes = utf8.encode(normalizedPhone.toLowerCase().trim());
    return sha256.convert(bytes).toString();
  }

  /// Check if a string looks like a phone number vs email.
  static bool isPhoneNumber(String input) {
    final cleaned = input.trim();
    // Starts with + or 0 or is all digits
    if (cleaned.startsWith('+') || cleaned.startsWith('0')) return true;
    if (RegExp(
      r'^\d{10,15}$',
    ).hasMatch(cleaned.replaceAll(RegExp(r'[\s\-]'), ''))) {
      return true;
    }
    return false;
  }

  /// Check if a string is a valid email format.
  static bool isEmail(String input) {
    return RegExp(
      r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
    ).hasMatch(input.trim());
  }

  /// Generate an internal alias email from phone hash.
  /// Used when user doesn't provide a real email.
  static String generateAliasEmail(String phoneHash) {
    return '$phoneHash@users.chawa.invalid';
  }
}

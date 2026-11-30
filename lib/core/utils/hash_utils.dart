import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Utilities for hashing and security.
class HashUtils {
  HashUtils._();

  /// Hashes a phone number using SHA-256 for privacy-preserving aliases.
  /// Ensure the phone number is normalized to E.164 format before hashing.
  static String hashPhone(String normalizedPhone) {
    // We add a hardcoded salt to prevent simple rainbow table attacks on BD numbers
    const salt = "chawa_bd_2026";
    final bytes = utf8.encode(normalizedPhone + salt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Generates a simple gravatar URL based on an email hash.
  static String gravatarUrl(String email, {int size = 200}) {
    final cleanEmail = email.trim().toLowerCase();
    final bytes = utf8.encode(cleanEmail);
    final digest = md5.convert(bytes);
    return 'https://www.gravatar.com/avatar/${digest.toString()}?s=$size&d=identicon';
  }
}

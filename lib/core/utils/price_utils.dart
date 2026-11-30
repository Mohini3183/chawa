import 'dart:math';

/// Price, commission, and delivery fee calculations.
class PriceUtils {
  PriceUtils._();

  /// Calculate the final price after discount.
  ///
  /// [discountType] can be 'percentage' or 'fixed'.
  static double calculateFinalPrice({
    required double originalPrice,
    String? discountType,
    double? discountValue,
  }) {
    if (discountType == null || discountValue == null || discountValue <= 0) {
      return originalPrice;
    }

    switch (discountType) {
      case 'percentage':
        final discount = originalPrice * (discountValue / 100);
        return (originalPrice - discount).clampToZero();
      case 'fixed':
        return (originalPrice - discountValue).clampToZero();
      default:
        return originalPrice;
    }
  }

  /// Calculate discount percentage from original and final price.
  static int discountPercentage(double originalPrice, double finalPrice) {
    if (originalPrice <= 0) return 0;
    return ((1 - finalPrice / originalPrice) * 100).round().clamp(0, 100);
  }

  /// Calculate seller's net earning from a subtotal.
  static double calculateSellerNet({
    required double subtotal,
    required double commissionRate,
  }) {
    final commission = subtotal * (commissionRate / 100);
    return (subtotal - commission).clampToZero();
  }

  /// Calculate platform commission amount.
  static double calculateCommission({
    required double subtotal,
    required double commissionRate,
  }) {
    return subtotal * (commissionRate / 100);
  }

  /// Calculate delivery fee.
  ///
  /// Uses base fee + per-km fee if distance is available.
  static double calculateDeliveryFee({
    required double baseFee,
    required double perKmFee,
    double? distanceKm,
  }) {
    if (distanceKm == null || distanceKm <= 0) return baseFee;
    return baseFee + (perKmFee * distanceKm);
  }

  /// Calculate rider earning from delivery.
  static double calculateRiderEarning({
    required double baseEarning,
    required double perKmEarning,
    double? distanceKm,
  }) {
    if (distanceKm == null || distanceKm <= 0) return baseEarning;
    return baseEarning + (perKmEarning * distanceKm);
  }

  /// Format price in BDT.
  static String formatBDT(double amount) {
    return '৳${amount.toStringAsFixed(amount.truncateToDouble() == amount ? 0 : 2)}';
  }

  /// Format price with original and discounted.
  static String formatPriceRange(double min, double max) {
    if (min == max) return formatBDT(min);
    return '${formatBDT(min)} - ${formatBDT(max)}';
  }
}

const String kCurrencySymbol = '৳';
String formatCurrency(num amount) => '$kCurrencySymbol${amount.round()}';

/// Haversine distance calculator for approximate straight-line distance.
class DistanceUtils {
  DistanceUtils._();

  static const double _earthRadiusKm = 6371.0;

  /// Calculate approximate straight-line distance in km using Haversine formula.
  static double haversineDistance({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  static double _toRadians(double degree) => degree * pi / 180;

  /// Format distance for display.
  static String formatDistance(double km) {
    if (km < 1) {
      return '${(km * 1000).round()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  /// Estimate delivery time based on distance (rough estimate).
  static String estimateDeliveryTime(double? distanceKm) {
    if (distanceKm == null) return '30-60 min (est.)';
    if (distanceKm < 3) return '20-35 min (est.)';
    if (distanceKm < 7) return '30-50 min (est.)';
    if (distanceKm < 15) return '45-75 min (est.)';
    return '60-120 min (est.)';
  }
}

extension _DoubleClamp on double {
  double clampToZero() => this < 0 ? 0 : this;
}

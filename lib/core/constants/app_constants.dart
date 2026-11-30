/// Application-wide constants.
class AppConstants {
  AppConstants._();

  // ─── App Info ───
  static const String appName = 'Chawa';
  static const String appTagline = 'Bangladesh\'s Trusted Marketplace';
  static const String appVersion = '1.0.0';
  static const String supportPhone = '+8809610000000';
  static const String supportEmail = 'support@chawa.com.bd';

  // ─── Pagination ───
  static const int productsPageSize = 20;
  static const int ordersPageSize = 15;
  static const int messagesPageSize = 30;
  static const int videosPageSize = 10;
  static const int reviewsPageSize = 15;
  static const int notificationsPageSize = 20;
  static const int searchResultsPageSize = 20;
  static const int adminListPageSize = 25;
  static const int auditLogPageSize = 30;

  // ─── Media Limits ───
  static const int maxProductImages = 8;
  static const int maxReviewPhotos = 3;
  static const int maxImageSizeMB = 5;
  static const int maxVideoSizeMB = 20;
  static const int maxVideoSeconds = 30;
  static const int maxDocumentSizeMB = 10;
  static const int maxImageDimensionPx = 2000;

  // ─── Cart ───
  static const String cartStorageKey = 'chawa_cart';
  static const String recentSearchesKey = 'chawa_recent_searches';
  static const int maxRecentSearches = 10;

  // ─── Onboarding ───
  static const String onboardingCompleteKey = 'chawa_onboarding_complete';

  // ─── Feature Flags ───
  static const bool otpVerificationEnabled = false; // Spark-only: no SMS
  static const bool onlinePaymentEnabled =
      true; // Mock gateway active: see docs/setup_free_services.md

  // ─── Default Platform Settings ───
  static const double defaultCommissionRate = 5.0; // 5%
  static const double defaultDeliveryFeeBase = 60.0; // BDT
  static const double defaultDeliveryFeePerKm = 10.0; // BDT
  static const double defaultRiderEarningBase = 40.0; // BDT
  static const double defaultRiderEarningPerKm = 8.0; // BDT
  static const int defaultLowStockThreshold = 5;

  // ─── Validation ───
  static const int minPasswordLength = 6;
  static const int maxNameLength = 100;
  static const int maxDescriptionLength = 2000;
  static const int maxShortDescriptionLength = 500;
  static const int maxCaptionLength = 200;
  static const int maxMessageLength = 1000;
  static const int maxReviewLength = 1000;
  static const int maxAddressLength = 500;

  // ─── Auth ───
  static const String aliasDomain = 'users.chawa.invalid';

  static const String workerBaseUrl = String.fromEnvironment(
    'CHAWA_WORKER_BASE_URL',
    defaultValue: 'https://chawa-api.saymunsheikh24.workers.dev',
  );

  static const String recaptchaSiteKey = String.fromEnvironment(
    'CHAWA_RECAPTCHA_SITE_KEY',
    defaultValue: '',
  );

  // ─── Deep Links ───
  static const String deepLinkScheme = 'chawa';
  static const String webDomain = 'chawa.com.bd';
}

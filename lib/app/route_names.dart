/// Route name constants: no scattered string routes.
class RouteNames {
  RouteNames._();

  // ─── Public ───
  static const String splash = 'splash';
  static const String onboarding = 'onboarding';
  static const String welcome = 'welcome';
  static const String login = 'login';
  static const String registerCustomer = 'registerCustomer';
  static const String registerSeller = 'registerSeller';
  static const String registerRider = 'registerRider';
  static const String forgotPassword = 'forgotPassword';
  static const String restricted = 'restricted';

  // ─── Customer ───
  static const String customerHome = 'customerHome';
  static const String customerSearch = 'customerSearch';
  static const String customerSearchResults = 'customerSearchResults';
  static const String customerCategories = 'customerCategories';
  static const String customerVerifiedShops = 'customerVerifiedShops';
  static const String customerProductList = 'customerProductList';
  static const String customerProductDetails = 'customerProductDetails';
  static const String customerShopProfile = 'customerShopProfile';
  static const String customerVideoFeed = 'customerVideoFeed';
  static const String customerCart = 'customerCart';
  static const String customerCheckout = 'customerCheckout';
  static const String customerPayment = 'customerPayment';
  static const String customerOrderConfirmation = 'customerOrderConfirmation';
  static const String customerOrderTracking = 'customerOrderTracking';
  static const String customerWishlist = 'customerWishlist';
  static const String customerProfile = 'customerProfile';
  static const String customerOrderHistory = 'customerOrderHistory';
  static const String customerReview = 'customerReview';
  static const String customerHelpSupport = 'customerHelpSupport';
  static const String customerSettings = 'customerSettings';
  static const String customerNotifications = 'customerNotifications';
  static const String customerAiSearch = 'customerAiSearch';
  static const String customerChat = 'customerChat';
  static const String customerChatThread = 'customerChatThread';

  // ─── Seller ───
  static const String sellerVerification = 'sellerVerification';
  static const String sellerVerificationStatus = 'sellerVerificationStatus';
  static const String sellerDashboard = 'sellerDashboard';
  static const String sellerProducts = 'sellerProducts';
  static const String sellerAddEditProduct = 'sellerAddEditProduct';
  static const String sellerAddProduct = 'sellerAddProduct';
  static const String sellerEditProduct = 'sellerEditProduct';
  static const String sellerInventory = 'sellerInventory';
  static const String sellerOrders = 'sellerOrders';
  // sellerOrderDetails, sellerNewOrders, sellerOrderProcessing, sellerOrderHistory : 
  // functionality consolidated into seller_orders_screen.dart (tab-based).
  // Route constants removed per Phase 2 route audit to eliminate dead code.
  static const String sellerChat = 'sellerChat';
  static const String sellerChatThread = 'sellerChatThread';
  static const String sellerVideos = 'sellerVideos';
  static const String sellerUploadVideo = 'sellerUploadVideo';
  static const String sellerPromotions = 'sellerPromotions';
  static const String sellerAnalytics = 'sellerAnalytics';
  static const String sellerEarnings = 'sellerEarnings';
  static const String sellerHelp = 'sellerHelp';

  // Rider Routes
  static const String riderDashboard = 'riderDashboard';
  static const String riderPendingStatus = 'riderPendingStatus';
  static const String riderAvailableOrders = 'riderAvailableOrders';
  static const String riderDeliveryDetails = 'riderDeliveryDetails';
  static const String riderActiveDelivery = 'riderActiveDelivery';
  static const String riderEarnings = 'riderEarnings';
  static const String riderProfile = 'riderProfile';
  static const String riderSettings = 'riderSettings';
  static const String riderHelp = 'riderHelp';
  static const String riderNotifications = 'riderNotifications';
  static const String riderChat = 'riderChat';
  static const String riderChatThread = 'riderChatThread';

  // ─── Shared Features (Chat & Notifications) ───
  static const String globalChatList = 'globalChatList';
  static const String globalChatThread = 'globalChatThread';
  static const String globalNotifications = 'globalNotifications';

  static const String sellerShopProfile = 'sellerShopProfile';
  static const String sellerShopPreview = 'sellerShopPreview';
  static const String sellerNotifications = 'sellerNotifications';
  static const String sellerSettings = 'sellerSettings';

  // ─── Admin ───
  static const String adminDashboard = 'adminDashboard';
  static const String adminVerifications = 'adminVerifications';
  static const String adminEntities = 'adminEntities';
  static const String adminSellers = 'adminSellers';
  static const String adminUsers = 'adminUsers';
  static const String adminRiders = 'adminRiders';
  static const String adminProducts = 'adminProducts';
  static const String adminOrders = 'adminOrders';
  static const String adminComplaints = 'adminComplaints';
  static const String adminVideos = 'adminVideos';
  static const String adminCategories = 'adminCategories';
  static const String adminPromotions = 'adminPromotions';
  static const String adminAnalytics = 'adminAnalytics';
  static const String adminNotifications = 'adminNotifications';
  static const String adminSettings = 'adminSettings';
  static const String adminRoles = 'adminRoles';
  static const String adminAuditLogs = 'adminAuditLogs';
}

/// Route path constants.
class RoutePaths {
  RoutePaths._();

  // ─── Public ───
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String registerCustomer = '/register/customer';
  static const String registerSeller = '/register/seller';
  static const String registerRider = '/register/rider';
  static const String forgotPassword = '/recover';
  static const String restricted = '/restricted';

  // ─── Customer ───
  static const String customerHome = '/customer/home';
  static const String customerSearch = '/customer/search';
  static const String customerSearchResults = '/customer/search/results';
  static const String customerCategories = '/customer/categories';
  static const String customerVerifiedShops = '/customer/verified-shops';
  static const String customerProductList = '/customer/products';
  static const String customerProductDetails = '/customer/products/:id';
  static String productDetails(String id) => '/customer/products/$id';

  static const String customerShopProfile = '/customer/shops/:id';
  static String shopProfile(String id) => '/customer/shops/$id';

  static const String customerVideoFeed = '/customer/videos';
  static const String customerCart = '/customer/cart';
  static const String customerCheckout = '/customer/checkout';
  static const String customerPayment = '/customer/payment';
  static const String customerOrderConfirmation =
      '/customer/order-confirmation/:id';
  static const String customerOrderTracking = '/customer/orders/:id';
  static const String customerWishlist = '/customer/wishlist';
  static const String customerProfile = '/customer/profile';
  static const String customerOrderHistory = '/customer/orders';
  static const String customerReview =
      '/customer/review/:orderId/:productId/:shopId';
  static const String customerHelpSupport = '/customer/help';
  static const String customerSettings = '/customer/settings';
  static const String customerNotifications = '/customer/notifications';
  static const String customerAiSearch = '/customer/ai-search';
  static const String customerChat = '/customer/chat';
  static const String customerChatThread = '/customer/chat/:id';

  // ─── Seller Routes ───
  static const String sellerVerification = '/seller/verification';
  static const String sellerVerificationStatus = '/seller/verification-status';
  static const String sellerDashboard = '/seller/dashboard';
  static const String sellerProducts = '/seller/products';
  static const String sellerAddEditProduct = '/seller/products/edit';
  static const String sellerAddProduct = '/seller/products/new';
  static const String sellerEditProduct = '/seller/products/:id/edit';
  static const String sellerInventory = '/seller/inventory';
  static const String sellerOrders = '/seller/orders';
  static const String sellerOrderDetails = '/seller/orders/:id';
  static const String sellerChat = '/seller/chat';
  static const String sellerChatThread = '/seller/chat/:id';
  static const String sellerVideos = '/seller/videos';
  static const String sellerVideoUpload = '/seller/videos/upload';
  static const String sellerUploadVideo = '/seller/videos/upload-video';
  static const String sellerPromotions = '/seller/promotions';
  static const String sellerAnalytics = '/seller/analytics';
  static const String sellerEarnings = '/seller/earnings';

  // ─── Shared Features (Chat & Notifications) ───
  static const String globalChatList = '/chat';
  static const String globalChatThread = '/chat/:threadId';
  static const String globalNotifications = '/notifications';

  static const String sellerShopProfile = '/seller/shop';
  static const String sellerShopPreview = '/seller/shop/preview';
  static const String sellerNotifications = '/seller/notifications';
  static const String sellerSettings = '/seller/settings';
  static const String sellerHelp = '/seller/help';

  // ─── Rider ───
  static const String riderDashboard = '/rider/dashboard';
  static const String riderPendingStatus = '/rider/pending';
  static const String riderAvailableOrders = '/rider/orders';
  static const String riderDeliveryDetails = '/rider/deliveries/:id';
  static const String riderActiveDelivery = '/rider/active';
  static const String riderEarnings = '/rider/earnings';
  static const String riderProfile = '/rider/profile';
  static const String riderSettings = '/rider/settings';
  static const String riderHelp = '/rider/help';
  static const String riderNotifications = '/rider/notifications';
  static const String riderChat = '/rider/chat';
  static const String riderChatThread = '/rider/chat/:id';

  // ─── Admin ───
  static const String adminDashboard = '/admin/dashboard';
  static const String adminVerifications = '/admin/verifications';
  static const String adminEntities = '/admin/entities';
  static const String adminSellers = '/admin/sellers';
  static const String adminUsers = '/admin/users';
  static const String adminRiders = '/admin/riders';
  static const String adminComplaints = '/admin/complaints';
  static const String adminPromotions = '/admin/promotions';
  static const String adminSettings = '/admin/settings';
  static const String adminOrders = '/admin/orders';
  static const String adminProducts = '/admin/products';
  static const String adminVideos = '/admin/videos';
  static const String adminCategories = '/admin/categories';
  static const String adminAnalytics = '/admin/analytics';
  static const String adminNotifications = '/admin/notifications';
  static const String adminRoles = '/admin/roles';
  static const String adminAuditLogs = '/admin/audit-logs';
}

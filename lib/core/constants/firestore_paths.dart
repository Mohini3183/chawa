/// Firestore collection and document path constants.
///
/// Centralized path definitions to prevent scattered string routes.
class FirestorePaths {
  FirestorePaths._();

  // ─── Top-level collections ───
  static const String users = 'users';
  static const String loginAliases = 'loginAliases';
  static const String adminInvites = 'adminInvites';
  static const String sellerApplications = 'sellerApplications';
  static const String groundVerifications = 'groundVerifications';
  static const String shops = 'shops';
  static const String categories = 'categories';
  static const String products = 'products';
  static const String videos = 'videos';
  static const String videoLikes = 'videoLikes';
  static const String videoSaves = 'videoSaves';
  static const String shopFollows = 'shopFollows';
  static const String orders = 'orders';
  static const String deliveryRequests = 'deliveryRequests';
  static const String conversations = 'conversations';
  static const String reviews = 'reviews';
  static const String supportTickets = 'supportTickets';
  static const String complaints = 'complaints';
  static const String wallets = 'wallets';
  static const String transactions = 'transactions';
  static const String reports = 'reports';
  static const String promotions = 'promotions';
  static const String banners = 'banners';
  static const String adminRoleTemplates = 'adminRoleTemplates';
  static const String auditLogs = 'auditLogs';
  static const String mediaAssets = 'mediaAssets';
  static const String clientLogs = 'clientLogs';
  static const String broadcastRequests = 'broadcastRequests';

  // ─── Singleton documents ───
  static const String platformSettings = 'platformSettings';
  static const String platformSettingsGeneral = 'platformSettings/general';

  // ─── Subcollections ───
  static String userAddresses(String uid) => '$users/$uid/addresses';
  static String userAddress(String uid, String addressId) =>
      '$users/$uid/addresses/$addressId';

  static String userWishlist(String uid) => '$users/$uid/wishlist';
  static String userWishlistItem(String uid, String productId) =>
      '$users/$uid/wishlist/$productId';

  static String userNotifications(String uid) => '$users/$uid/notifications';
  static String userNotification(String uid, String notificationId) =>
      '$users/$uid/notifications/$notificationId';

  static String deviceTokens(String uid) => 'deviceTokens/$uid/tokens';
  static String deviceToken(String uid, String tokenId) =>
      'deviceTokens/$uid/tokens/$tokenId';

  static String conversationMessages(String conversationId) =>
      '$conversations/$conversationId/messages';
  static String conversationMessage(String conversationId, String messageId) =>
      '$conversations/$conversationId/messages/$messageId';

  static String ticketMessages(String ticketId) =>
      '$supportTickets/$ticketId/messages';
  static String ticketMessage(String ticketId, String messageId) =>
      '$supportTickets/$ticketId/messages/$messageId';

  // ─── Document paths ───
  static String user(String uid) => '$users/$uid';
  static String loginAlias(String phoneHash) => '$loginAliases/$phoneHash';
  static String adminInvite(String inviteId) => '$adminInvites/$inviteId';
  static String sellerApplication(String applicationId) =>
      '$sellerApplications/$applicationId';
  static String groundVerification(String id) => '$groundVerifications/$id';
  static String shop(String shopId) => '$shops/$shopId';
  static String category(String categoryId) => '$categories/$categoryId';
  static String product(String productId) => '$products/$productId';
  static String video(String videoId) => '$videos/$videoId';
  static String order(String orderId) => '$orders/$orderId';
  static String deliveryRequest(String orderId) => '$deliveryRequests/$orderId';
  static String conversation(String conversationId) =>
      '$conversations/$conversationId';
  static String review(String reviewId) => '$reviews/$reviewId';
  static String complaint(String complaintId) => '$complaints/$complaintId';
  static String supportTicket(String ticketId) => '$supportTickets/$ticketId';
  static String promotion(String promotionId) => '$promotions/$promotionId';
  static String banner(String bannerId) => '$banners/$bannerId';
  static String auditLog(String logId) => '$auditLogs/$logId';
  static String mediaAsset(String assetId) => '$mediaAssets/$assetId';

  // ─── Composite IDs ───
  static String videoLikeId(String videoId, String userId) =>
      '${videoId}_$userId';
  static String videoSaveId(String videoId, String userId) =>
      '${videoId}_$userId';
  static String shopFollowId(String shopId, String userId) =>
      '${shopId}_$userId';
  static String reviewId(String orderId, String productId) =>
      '${orderId}_$productId';
}

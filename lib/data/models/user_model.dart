import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums/user_role.dart';
import 'enums/account_status.dart';

/// Canonical user document: `users/{uid}`
///
/// Every user in Chawa has exactly one of these.
/// Role, status, permissions, seller/rider IDs are admin-controlled.
class UserModel {
  final String uid;
  final UserRole role;
  final AccountStatus accountStatus;
  final String fullName;
  final String phoneNormalized;
  final String phoneDisplay;
  final String? realEmail;
  final String authEmail;
  final String? photoUrl;
  final String preferredLanguage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastLoginAt;
  final bool isProfileComplete;
  final bool notificationEnabled;
  final List<String>? adminPermissions;
  final String? sellerId;
  final String? riderProfileId;
  final String? verificationStatus;
  final String? suspensionReason;
  final DateTime? deletedAt;
  final bool? isOnline;
  final String? activeOrderId;

  final int chawaCoins;
  final DateTime? lastCheckIn;

  const UserModel({
    required this.uid,
    required this.role,
    required this.accountStatus,
    required this.fullName,
    required this.phoneNormalized,
    required this.phoneDisplay,
    this.realEmail,
    required this.authEmail,
    this.photoUrl,
    this.preferredLanguage = 'en',
    required this.createdAt,
    required this.updatedAt,
    this.lastLoginAt,
    this.isProfileComplete = false,
    this.notificationEnabled = true,
    this.adminPermissions,
    this.sellerId,
    this.riderProfileId,
    this.verificationStatus,
    this.suspensionReason,
    this.deletedAt,
    this.isOnline,
    this.activeOrderId,
    this.chawaCoins = 0,
    this.lastCheckIn,
  });

  bool get isSuspended => accountStatus == AccountStatus.suspended;
  bool get isDeleted => accountStatus == AccountStatus.deleted;
  bool get isActive => accountStatus == AccountStatus.active;
  bool get isAdmin => role == UserRole.admin;
  bool get isSeller => role == UserRole.seller;
  bool get isRider => role == UserRole.rider;
  bool get isCustomer => role == UserRole.customer;

  bool hasPermission(String permission) {
    if (!isAdmin) return false;
    if (adminPermissions == null) return false;
    // Super Admin has all permissions
    if (adminPermissions!.contains('super_admin')) return true;
    return adminPermissions!.contains(permission);
  }

  factory UserModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return UserModel(
      uid: (map['uid'] as String?) ?? docId ?? '',
      role: UserRole.fromString(map['role'] as String? ?? 'customer'),
      accountStatus: AccountStatus.fromString(
        map['accountStatus'] as String? ?? 'active',
      ),
      fullName: map['fullName'] as String? ?? '',
      phoneNormalized: map['phoneNormalized'] as String? ?? '',
      phoneDisplay: map['phoneDisplay'] as String? ?? '',
      realEmail: map['realEmail'] as String?,
      authEmail: map['authEmail'] as String? ?? '',
      photoUrl: map['photoUrl'] as String?,
      preferredLanguage: map['preferredLanguage'] as String? ?? 'en',
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
      lastLoginAt: map['lastLoginAt'] != null
          ? _parseTimestamp(map['lastLoginAt'])
          : null,
      isProfileComplete: map['isProfileComplete'] as bool? ?? false,
      notificationEnabled: map['notificationEnabled'] as bool? ?? true,
      adminPermissions: (map['adminPermissions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      sellerId: map['sellerId'] as String?,
      riderProfileId: map['riderProfileId'] as String?,
      verificationStatus: map['verificationStatus'] as String?,
      suspensionReason: map['suspensionReason'] as String?,
      deletedAt: map['deletedAt'] != null
          ? _parseTimestamp(map['deletedAt'])
          : null,
      isOnline: map['isOnline'] as bool?,
      activeOrderId: map['activeOrderId'] as String?,
      chawaCoins: map['chawaCoins'] as int? ?? 0,
      lastCheckIn: map['lastCheckIn'] != null
          ? _parseTimestamp(map['lastCheckIn'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'role': role.name,
      'accountStatus': accountStatus.name,
      'fullName': fullName,
      'phoneNormalized': phoneNormalized,
      'phoneDisplay': phoneDisplay,
      'realEmail': realEmail,
      'authEmail': authEmail,
      'photoUrl': photoUrl,
      'preferredLanguage': preferredLanguage,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastLoginAt': lastLoginAt != null
          ? Timestamp.fromDate(lastLoginAt!)
          : null,
      'isProfileComplete': isProfileComplete,
      'notificationEnabled': notificationEnabled,
      'adminPermissions': adminPermissions,
      'sellerId': sellerId,
      'riderProfileId': riderProfileId,
      'verificationStatus': verificationStatus,
      'suspensionReason': suspensionReason,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'isOnline': isOnline,
      'activeOrderId': activeOrderId,
      'chawaCoins': chawaCoins,
      'lastCheckIn': lastCheckIn != null ? Timestamp.fromDate(lastCheckIn!) : null,
    };
  }

  /// Safe builder for customer/guest registration
  Map<String, dynamic> toCustomerCreateMap() {
    return {
      'uid': uid,
      'role': 'customer',
      'accountStatus': 'active',
      'fullName': fullName,
      'phoneNormalized': phoneNormalized,
      'phoneDisplay': phoneDisplay,
      'realEmail': realEmail,
      'authEmail': authEmail,
      'photoUrl': photoUrl,
      'preferredLanguage': preferredLanguage,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastLoginAt': null,
      'isProfileComplete': isProfileComplete,
      'notificationEnabled': notificationEnabled,
    };
  }

  /// Safe builder for seller applicant registration
  Map<String, dynamic> toSellerApplicantUserCreateMap() {
    return {
      'uid': uid,
      'role': 'customer',
      'accountStatus': 'active',
      'fullName': fullName,
      'phoneNormalized': phoneNormalized,
      'phoneDisplay': phoneDisplay,
      'realEmail': realEmail,
      'authEmail': authEmail,
      'photoUrl': photoUrl,
      'preferredLanguage': preferredLanguage,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastLoginAt': null,
      'isProfileComplete': isProfileComplete,
      'notificationEnabled': notificationEnabled,
    };
  }

  /// Safe builder for rider registration
  Map<String, dynamic> toRiderCreateMap() {
    return {
      'uid': uid,
      'role': 'rider',
      'accountStatus': 'pending',
      'verificationStatus': 'submitted',
      'fullName': fullName,
      'phoneNormalized': phoneNormalized,
      'phoneDisplay': phoneDisplay,
      'realEmail': realEmail,
      'authEmail': authEmail,
      'photoUrl': photoUrl,
      'preferredLanguage': preferredLanguage,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastLoginAt': null,
      'isProfileComplete': isProfileComplete,
      'notificationEnabled': notificationEnabled,
      'isOnline': false,
    };
  }

  /// Safe profile fields a user can update themselves.
  Map<String, dynamic> toProfileUpdateMap({
    String? fullName,
    String? photoUrl,
    String? preferredLanguage,
    bool? notificationEnabled,
  }) {
    final map = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
    if (fullName != null) map['fullName'] = fullName;
    if (photoUrl != null) map['photoUrl'] = photoUrl;
    if (preferredLanguage != null) map['preferredLanguage'] = preferredLanguage;
    if (notificationEnabled != null) {
      map['notificationEnabled'] = notificationEnabled;
    }
    return map;
  }

  UserModel copyWith({
    String? uid,
    UserRole? role,
    AccountStatus? accountStatus,
    String? fullName,
    String? phoneNormalized,
    String? phoneDisplay,
    String? realEmail,
    String? authEmail,
    String? photoUrl,
    String? preferredLanguage,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastLoginAt,
    bool? isProfileComplete,
    bool? notificationEnabled,
    List<String>? adminPermissions,
    String? sellerId,
    String? riderProfileId,
    String? verificationStatus,
    String? suspensionReason,
    DateTime? deletedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
      fullName: fullName ?? this.fullName,
      phoneNormalized: phoneNormalized ?? this.phoneNormalized,
      phoneDisplay: phoneDisplay ?? this.phoneDisplay,
      realEmail: realEmail ?? this.realEmail,
      authEmail: authEmail ?? this.authEmail,
      photoUrl: photoUrl ?? this.photoUrl,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      isProfileComplete: isProfileComplete ?? this.isProfileComplete,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      adminPermissions: adminPermissions ?? this.adminPermissions,
      sellerId: sellerId ?? this.sellerId,
      riderProfileId: riderProfileId ?? this.riderProfileId,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      suspensionReason: suspensionReason ?? this.suspensionReason,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}


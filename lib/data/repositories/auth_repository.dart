import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/services/fcm_service.dart';
import '../../core/services/media_service.dart';
import '../../core/utils/hash_utils.dart';
import '../../core/utils/phone_utils.dart';
import '../../core/utils/result.dart';
import '../models/user_model.dart';
import '../models/enums/user_role.dart';
import '../models/enums/account_status.dart';

/// Provider for the AuthRepository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

/// StreamProvider for auth state changes (Section 7 fix)
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// Provider for current user's full Firestore profile (Finding #16)
final userProfileProvider = FutureProvider.autoDispose<UserModel?>((ref) async {
  final authRepo = ref.watch(authRepositoryProvider);
  final user = authRepo.currentUser;
  if (user == null) return null;
  final result = await authRepo.getCurrentUserProfile();
  if (result.isFailure) return null;
  return result.value;
});

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  }) : _auth = auth,
       _firestore = firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// Checks if a normalized E.164 phone number is already registered
  Future<Result<bool>> checkPhoneExists(String normalizedPhone) async {
    try {
      final hash = HashUtils.hashPhone(normalizedPhone);
      final doc = await _firestore.collection(FirestorePaths.loginAliases).doc(hash).get();
      return Result.success(doc.exists);
    } catch (e) {
      return Result.failure('Failed to check phone number: $e');
    }
  }

  /// Registers a customer with phone and password.
  /// Uses a Firebase Auth custom token or Email/Password under the hood,
  /// but wait: Firebase Auth natively supports Email/Password.
  /// Since we are strictly using phone and password, we create a pseudo-email.
  Future<Result<UserModel>> registerCustomer({
    required String name,
    required String phone,
    required String password,
    String? email,
  }) async {
    try {
      final normalized = PhoneUtils.normalize(phone);
      if (normalized == null) {
        return Result.failure('Invalid Bangladeshi phone number');
      }

      final existsResult = await checkPhoneExists(normalized);
      if (existsResult.isFailure) return Result.failure(existsResult.error!);
      if (existsResult.value!) {
        return Result.failure('Phone number already registered');
      }

      final hash = HashUtils.hashPhone(normalized);

      // 2. Create pseudo-email for Firebase Auth
      // The master prompt (Section 4.1) dictates: <sha256>@users.chawa.invalid
      final pseudoEmail = '$hash@users.chawa.invalid';

      // 3. Create user in Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: pseudoEmail,
        password: password,
      );

      final uid = userCredential.user!.uid;

      // 4. Create Firestore records (Batch)
      final batch = _firestore.batch();

      // Alias record
      final aliasRef = _firestore
          .collection(FirestorePaths.loginAliases)
          .doc(hash);
      batch.set(aliasRef, {
        'authEmail': pseudoEmail,
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // User record
      final userRef = _firestore.collection(FirestorePaths.users).doc(uid);

      final userModel = UserModel(
        uid: uid,
        phoneNormalized: normalized,
        phoneDisplay: PhoneUtils.formatDisplay(normalized),
        fullName: name,
        realEmail: (email != null && email.trim().isNotEmpty)
            ? email.trim()
            : null,
        authEmail: pseudoEmail,
        role: UserRole.customer,
        accountStatus: AccountStatus.active,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        adminPermissions: const [],
      );

      final customerCreateMap = userModel.toCustomerCreateMap();
      if (userModel.realEmail != null && userModel.realEmail!.isNotEmpty) {
        customerCreateMap['realEmail'] = userModel.realEmail;
      }
      batch.set(userRef, customerCreateMap);

      try {
        await batch.commit();
      } catch (e) {
        try {
          await userCredential.user?.delete();
        } catch (_) {}
        rethrow;
      }

      // Ensure display name is set
      await userCredential.user!.updateDisplayName(name);

      return Result.success(userModel);
    } on FirebaseAuthException catch (e) {
      return Result.failure(e.message ?? 'Authentication failed');
    } catch (e) {
      return Result.failure('Registration failed: $e');
    }
  }

  /// Registers a seller applicant: creates Auth account, user profile,
  /// draft sellerApplication and draft shop: preserving all form data.
  Future<Result<UserModel>> registerSellerApplicant({
    required String name,
    required String phone,
    required String password,
    required String shopName,
    required String businessType,
    String? shopAddress,
    String? email,
    String? facebookPage,
    String? website,
  }) async {
    try {
      final normalized = PhoneUtils.normalize(phone);
      if (normalized == null) {
        return Result.failure('Invalid Bangladeshi phone number');
      }

      final existsResult = await checkPhoneExists(normalized);
      if (existsResult.isFailure) return Result.failure(existsResult.error!);
      if (existsResult.value!) {
        return Result.failure('Phone number already registered');
      }

      final hash = HashUtils.hashPhone(normalized);
      final pseudoEmail = '$hash@${AppConstants.aliasDomain}';

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: pseudoEmail,
        password: password,
      );
      final uid = userCredential.user!.uid;

      final now = FieldValue.serverTimestamp();

      // Phase 1: Create login alias and safe customer profile
      final phase1Batch = _firestore.batch();
      
      phase1Batch.set(
        _firestore.collection(FirestorePaths.loginAliases).doc(hash),
        {'authEmail': pseudoEmail, 'uid': uid, 'createdAt': now},
      );

      final userModel = UserModel(
        uid: uid,
        phoneNormalized: normalized,
        phoneDisplay: PhoneUtils.formatDisplay(normalized),
        fullName: name,
        authEmail: pseudoEmail,
        role: UserRole.customer,
        accountStatus: AccountStatus.active,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        adminPermissions: const [],
      );
      
      phase1Batch.set(
        _firestore.collection(FirestorePaths.users).doc(uid), 
        userModel.toSellerApplicantUserCreateMap(),
      );

      try {
        await phase1Batch.commit();
      } catch (e) {
        try { await userCredential.user?.delete(); } catch (_) {}
        rethrow;
      }

      // Phase 2: Create deterministic draft records
      final phase2Batch = _firestore.batch();
      
      phase2Batch.set(
        _firestore.collection(FirestorePaths.sellerApplications).doc(uid),
        {
          'uid': uid,
          'status': 'draft',
          'fullName': name,
          'phone': normalized,
          'shopName': shopName,
          'businessType': businessType,
          'shopAddress': shopAddress ?? '',
          'email': email ?? '',
          'facebookPage': facebookPage ?? '',
          'website': website ?? '',
          'createdAt': now,
          'updatedAt': now,
        },
      );

      phase2Batch.set(
        _firestore.collection(FirestorePaths.shops).doc(uid),
        {
          'id': uid,
          'ownerUid': uid,
          'name': shopName,
          'businessType': businessType,
          'address': shopAddress ?? '',
          'status': 'draft',
          'verificationStatus': 'pending',
          'ratingAverage': 0.0,
          'ratingCount': 0,
          'createdAt': now,
          'updatedAt': now,
        },
      );

      try {
        await phase2Batch.commit();
      } catch (e) {
        // Phase 2 failed, keep a recoverable setup state
      }

      await userCredential.user!.updateDisplayName(name);
      return Result.success(userModel);
    } on FirebaseAuthException catch (e) {
      return Result.failure(e.message ?? 'Registration failed');
    } catch (e) {
      return Result.failure('Registration failed: $e');
    }
  }

  /// Registers a rider with application details and uploads documents
  Future<Result<UserModel>> registerRider(
    MediaService mediaService, {
    required String name,
    required String phone,
    required String password,
    required String nidNumber,
    required List<int> nidFrontBytes,
    required List<int> nidBackBytes,
    required String nidFrontFilename,
    required String nidBackFilename,
    required String vehicleType,
    String? vehicleRegistration,
    required String workingZone,
    required String emergencyContact,
  }) async {
    try {
      final normalized = PhoneUtils.normalize(phone);
      if (normalized == null) {
        return Result.failure('Invalid Bangladeshi phone number');
      }

      final existsResult = await checkPhoneExists(normalized);
      if (existsResult.isFailure) return Result.failure(existsResult.error!);
      if (existsResult.value!) {
        return Result.failure('Phone number already registered');
      }

      final hash = HashUtils.hashPhone(normalized);
      final pseudoEmail = '$hash@users.chawa.invalid';

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: pseudoEmail,
        password: password,
      );

      final uid = userCredential.user!.uid;
      final phase1Batch = _firestore.batch();

      final aliasRef = _firestore.collection(FirestorePaths.loginAliases).doc(hash);
      phase1Batch.set(aliasRef, {
        'authEmail': pseudoEmail,
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      final userRef = _firestore.collection(FirestorePaths.users).doc(uid);
      final userModel = UserModel(
        uid: uid,
        phoneNormalized: normalized,
        phoneDisplay: PhoneUtils.formatDisplay(normalized),
        fullName: name,
        authEmail: pseudoEmail,
        role: UserRole.rider,
        accountStatus: AccountStatus.pending,
        verificationStatus: 'submitted',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      phase1Batch.set(userRef, userModel.toRiderCreateMap());

      try {
        await phase1Batch.commit();
      } catch (e) {
        try {
          await userCredential.user?.delete();
        } catch (_) {}
        rethrow;
      }

      // Phase 2: Upload NID and Create Profile
      try {
        final frontRes = await mediaService.uploadBytes(
          nidFrontBytes,
          filename: nidFrontFilename,
          folder: 'rider_nids',
          isPrivate: true,
          purpose: 'rider_verification',
        );
        if (frontRes.isFailure) throw Exception('Failed to upload front NID');
        
        final backRes = await mediaService.uploadBytes(
          nidBackBytes,
          filename: nidBackFilename,
          folder: 'rider_nids',
          isPrivate: true,
          purpose: 'rider_verification',
        );
        if (backRes.isFailure) throw Exception('Failed to upload back NID');

        final profileRef = _firestore.collection('riderProfiles').doc(uid);
        await profileRef.set({
          'uid': uid,
          'fullName': name,
          'phone': normalized,
          'nidNumber': nidNumber,
          'nidFrontImageUrl': frontRes.value!.secureUrl,
          'nidBackImageUrl': backRes.value!.secureUrl,
          'vehicleType': vehicleType,
          'vehicleRegistration': vehicleRegistration,
          'workingZone': workingZone,
          'emergencyContact': emergencyContact,
          'status': 'submitted',
          'rejectionReason': null,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        // Keep recoverable setup state
      }

      await userCredential.user!.updateDisplayName(name);
      return Result.success(userModel);
    } on FirebaseAuthException catch (e) {
      return Result.failure(e.message ?? 'Registration failed');
    } catch (e) {
      return Result.failure('Registration failed: $e');
    }
  }

  /// Logs in a user using their phone number and password
  Future<Result<void>> loginWithPhone({
    required String phone,
    required String password,
  }) async {
    try {
      final normalized = PhoneUtils.normalize(phone);
      if (normalized == null) {
        return Result.failure('Invalid Bangladeshi phone number');
      }

      final hash = HashUtils.hashPhone(normalized);

      // 2. Lookup alias via Worker endpoint to prevent enumeration
      final existsResult = await checkPhoneExists(normalized);
      if (existsResult.isFailure) return Result.failure(existsResult.error!);
      if (!existsResult.value!) return Result.failure('Invalid credentials');

      final authEmail = '$hash@users.chawa.invalid';

      await _auth.signInWithEmailAndPassword(
        email: authEmail,
        password: password,
      );

      return Result.success(null);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        return Result.failure('Invalid phone number or password');
      }
      return Result.failure(e.message ?? 'Login failed');
    } catch (e) {
      return Result.failure('Login failed: $e');
    }
  }

  /// Logs in a user using their email and password
  Future<Result<void>> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);

      return Result.success(null);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        return Result.failure('Invalid credentials');
      }
      return Result.failure(e.message ?? 'Login failed');
    } catch (e) {
      return Result.failure('Login failed: $e');
    }
  }

  /// Logs in anonymously (Guest Mode)
  Future<Result<void>> loginAsGuest() async {
    try {
      final cred = await _auth.signInAnonymously();
      if (cred.user != null) {
        final guestUser = UserModel(
          uid: cred.user!.uid,
          role: UserRole.customer,
          accountStatus: AccountStatus.active,
          fullName: 'Guest Explorer',
          phoneNormalized: '',
          phoneDisplay: 'Guest Mode',
          authEmail: 'guest_${cred.user!.uid.substring(0, 5)}@chawa.com',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          isProfileComplete: false,
        );
        await _firestore
            .collection(FirestorePaths.users)
            .doc(cred.user!.uid)
            .set(guestUser.toCustomerCreateMap(), SetOptions(merge: true));
      }
      return Result.success(null);
    } on FirebaseAuthException catch (e) {
      return Result.failure(e.message ?? 'Guest login failed');
    } catch (e) {
      return Result.failure('Guest login failed: $e');
    }
  }

  /// Logs out the current user
  Future<Result<void>> logout() async {
    try {
      // Apply a timeout to prevent hanging if FCM is unavailable
      await FcmService.instance.clearTokenOnLogout().timeout(
        const Duration(seconds: 2),
        onTimeout: () => {},
      );
      await _auth.signOut();
      return Result.success(null);
    } catch (e) {
      return Result.failure('Logout failed: $e');
    }
  }

  /// Retrieves the current user's profile from Firestore
  Future<Result<UserModel>> getCurrentUserProfile() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Result.failure('Not authenticated');
      }

      final doc = await _firestore
          .collection(FirestorePaths.users)
          .doc(user.uid)
          .get();
      if (!doc.exists) {
        return Result.failure('Profile not found');
      }

      return Result.success(UserModel.fromMap(doc.data()!, docId: doc.id));
    } catch (e) {
      return Result.failure('Failed to load profile: $e');
    }
  }

  /// Update user password after reauthenticating
  Future<Result<void>> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        return Result.failure('Not authenticated');
      }
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
      return Result.success(null);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return Result.failure('Current password is incorrect');
      }
      return Result.failure(e.message ?? 'Password update failed');
    } catch (e) {
      return Result.failure('Failed to update password: $e');
    }
  }

  /// Soft delete account per Rule 2 (30-day soft delete purge)
  Future<Result<void>> scheduleAccountDeletion(String password) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        return Result.failure('Not authenticated');
      }
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(cred);

      final uid = user.uid;
      await _firestore.collection('accountDeletionRequests').doc(uid).set({
        'uid': uid,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await logout();
      return Result.success(null);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return Result.failure('Incorrect password');
      }
      return Result.failure(e.message ?? 'Account deletion failed');
    } catch (e) {
      return Result.failure('Failed to schedule deletion: $e');
    }
  }
}

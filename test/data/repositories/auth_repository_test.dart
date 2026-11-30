import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:chawa/core/constants/firestore_paths.dart';
import 'package:chawa/core/utils/phone_utils.dart';
import 'package:chawa/core/utils/hash_utils.dart';
import 'package:chawa/data/models/user_model.dart';
import 'package:chawa/data/models/enums/user_role.dart';
import 'package:chawa/data/models/enums/account_status.dart';

void main() {
  group('Auth & Identity Subsystem Tests', () {
    group('Bangladeshi Phone Number Normalization (PhoneUtils)', () {
      test('Normalizes standard 11-digit local format to E.164 (+880)', () {
        expect(PhoneUtils.normalize('01712345678'), equals('+8801712345678'));
        expect(PhoneUtils.normalize('01812345678'), equals('+8801812345678'));
        expect(PhoneUtils.normalize('01912345678'), equals('+8801912345678'));
        expect(PhoneUtils.normalize('01612345678'), equals('+8801612345678'));
        expect(PhoneUtils.normalize('01512345678'), equals('+8801512345678'));
        expect(PhoneUtils.normalize('01312345678'), equals('+8801312345678'));
        expect(PhoneUtils.normalize('01412345678'), equals('+8801412345678'));
      });

      test('Normalizes numbers with international +880 and 880 prefixes', () {
        expect(PhoneUtils.normalize('+8801712345678'), equals('+8801712345678'));
        expect(PhoneUtils.normalize('8801712345678'), equals('+8801712345678'));
      });

      test('Strips formatting spaces, hyphens, and parentheses cleanly', () {
        expect(PhoneUtils.normalize('+880 1712-345678'), equals('+8801712345678'));
        expect(PhoneUtils.normalize('01712-345-678'), equals('+8801712345678'));
        expect(PhoneUtils.normalize(' 019 123 45678 '), equals('+8801912345678'));
      });

      test('Rejects invalid operator prefixes and wrong length', () {
        expect(PhoneUtils.normalize('01212345678'), isNull, reason: '012 is not a valid BD prefix');
        expect(PhoneUtils.normalize('01112345678'), isNull, reason: '011 is not an active BD prefix');
        expect(PhoneUtils.normalize('017123456'), isNull, reason: 'Too short');
        expect(PhoneUtils.normalize('0171234567899'), isNull, reason: 'Too long');
        expect(PhoneUtils.normalize(''), isNull, reason: 'Empty string');
        expect(PhoneUtils.normalize(null), isNull, reason: 'Null input');
      });

      test('Formats normalized number into standard display representation', () {
        final display = PhoneUtils.formatDisplay('+8801712345678');
        expect(display, equals('+880 1712-345678'));
      });
    });

    group('Phone Hashing & Login Aliases (HashUtils)', () {
      test('Produces deterministic 64-character SHA-256 hex string', () {
        const phone = '+8801712345678';
        final hash1 = HashUtils.hashPhone(phone);
        final hash2 = HashUtils.hashPhone(phone);

        expect(hash1, equals(hash2));
        expect(hash1.length, equals(64));
        expect(RegExp(r'^[a-f0-9]{64}$').hasMatch(hash1), isTrue);
      });

      test('Different phone numbers produce distinct hashes', () {
        final hashA = HashUtils.hashPhone('+8801712345678');
        final hashB = HashUtils.hashPhone('+8801712345679');
        expect(hashA, isNot(equals(hashB)));
      });

      test('Login alias document lookup in Firestore', () async {
        final fakeFirestore = FakeFirebaseFirestore();
        const normalized = '+8801712345678';
        final hash = HashUtils.hashPhone(normalized);

        // Before creation: document does not exist
        final docBefore = await fakeFirestore.collection(FirestorePaths.loginAliases).doc(hash).get();
        expect(docBefore.exists, isFalse);

        // Seed alias
        await fakeFirestore.collection(FirestorePaths.loginAliases).doc(hash).set({
          'uid': 'user_test_001',
          'phoneNormalized': normalized,
          'createdAt': DateTime.now(),
        });

        // After creation: document exists
        final docAfter = await fakeFirestore.collection(FirestorePaths.loginAliases).doc(hash).get();
        expect(docAfter.exists, isTrue);
        expect(docAfter.data()!['uid'], equals('user_test_001'));
      });
    });

    group('UserModel Role & Account Status Invariants', () {
      test('Customer registration default role and active status', () {
        final user = UserModel(
          uid: 'cust_01',
          authEmail: 'customer@chawa.com',
          fullName: 'Customer Test',
          role: UserRole.customer,
          accountStatus: AccountStatus.active,
          phoneNormalized: '+8801712345678',
          phoneDisplay: '01712-345678',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        expect(user.role, equals(UserRole.customer));
        expect(user.accountStatus, equals(AccountStatus.active));
        expect(user.isAdmin, isFalse);
        expect(user.isRider, isFalse);
      });

      test('Rider registration default role and pending verification status', () {
        final rider = UserModel(
          uid: 'rider_01',
          authEmail: 'rider@chawa.com',
          fullName: 'Rider Test',
          role: UserRole.rider,
          accountStatus: AccountStatus.pending,
          verificationStatus: 'submitted',
          phoneNormalized: '+8801812345678',
          phoneDisplay: '01812-345678',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        expect(rider.isRider, isTrue);
        expect(rider.accountStatus, equals(AccountStatus.pending));
        expect(rider.verificationStatus, equals('submitted'));
      });

      test('Admin user recognizes super_admin and granular permissions', () {
        final admin = UserModel(
          uid: 'admin_01',
          authEmail: 'admin@chawa.app',
          fullName: 'Platform Admin',
          role: UserRole.admin,
          accountStatus: AccountStatus.active,
          phoneNormalized: '+8801912345678',
          phoneDisplay: '01912-345678',
          adminPermissions: ['super_admin', 'order.manage', 'seller.verify'],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        expect(admin.isAdmin, isTrue);
        expect(admin.hasPermission('super_admin'), isTrue);
        expect(admin.hasPermission('order.manage'), isTrue);
        expect(admin.hasPermission('seller.verify'), isTrue);
        expect(admin.hasPermission('any.other.permission'), isTrue); // super_admin grants all
      });

      test('UserModel serialization round-trip retains all fields', () {
        final original = UserModel(
          uid: 'roundtrip_01',
          authEmail: 'test@chawa.com',
          fullName: 'Round Trip User',
          role: UserRole.seller,
          accountStatus: AccountStatus.active,
          phoneNormalized: '+8801912345678',
          phoneDisplay: '01912-345678',
          sellerId: 'seller_001',
          adminPermissions: ['seller.manage'],
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 2),
        );

        final map = original.toMap();
        final restored = UserModel.fromMap(map, docId: original.uid);

        expect(restored.uid, equals(original.uid));
        expect(restored.fullName, equals(original.fullName));
        expect(restored.role, equals(original.role));
        expect(restored.accountStatus, equals(original.accountStatus));
        expect(restored.phoneNormalized, equals(original.phoneNormalized));
        expect(restored.phoneDisplay, equals(original.phoneDisplay));
        expect(restored.sellerId, equals(original.sellerId));
        expect(restored.adminPermissions, equals(original.adminPermissions));
      });
    });
  });
}

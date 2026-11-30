import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/firestore_paths.dart';

class DeliveryAddressModel {
  final String id;
  final String label;
  final String street;
  final String area;
  final String phone;
  final bool isSelected;

  const DeliveryAddressModel({
    required this.id,
    required this.label,
    required this.street,
    required this.area,
    required this.phone,
    this.isSelected = false,
  });

  String get fullDisplay => '$street, $area';

  DeliveryAddressModel copyWith({
    String? id,
    String? label,
    String? street,
    String? area,
    String? phone,
    bool? isSelected,
  }) {
    return DeliveryAddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      street: street ?? this.street,
      area: area ?? this.area,
      phone: phone ?? this.phone,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'street': street,
      'area': area,
      'phone': phone,
      'isSelected': isSelected,
    };
  }

  factory DeliveryAddressModel.fromMap(Map<String, dynamic> map, String id) {
    return DeliveryAddressModel(
      id: id,
      label: map['label'] as String? ?? '',
      street: map['street'] as String? ?? '',
      area: map['area'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      isSelected: map['isSelected'] as bool? ?? false,
    );
  }
}

final deliveryAddressListProvider =
    StreamProvider.autoDispose<List<DeliveryAddressModel>>((ref) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection(FirestorePaths.users)
          .doc(user.uid)
          .collection('addresses')
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => DeliveryAddressModel.fromMap(doc.data(), doc.id))
                .toList(),
          );
    });

final selectedDeliveryAddressProvider =
    Provider.autoDispose<DeliveryAddressModel?>((ref) {
      final list = ref.watch(deliveryAddressListProvider).valueOrNull ?? [];
      try {
        return list.firstWhere((a) => a.isSelected);
      } catch (_) {
        return list.isNotEmpty ? list.first : null;
      }
    });

class DeliveryAddressNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> selectAddress(
    String id,
    List<DeliveryAddressModel> currentList,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final batch = _firestore.batch();
    for (final addr in currentList) {
      final ref = _firestore
          .collection(FirestorePaths.users)
          .doc(user.uid)
          .collection('addresses')
          .doc(addr.id);
      batch.update(ref, {'isSelected': addr.id == id});
    }
    await batch.commit();
  }

  Future<void> addAddress({
    required String label,
    required String street,
    required String area,
    required String phone,
    required List<DeliveryAddressModel> currentList,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final batch = _firestore.batch();
    final newRef = _firestore
        .collection(FirestorePaths.users)
        .doc(user.uid)
        .collection('addresses')
        .doc();

    // Unselect others
    for (final addr in currentList) {
      if (addr.isSelected) {
        final ref = _firestore
            .collection(FirestorePaths.users)
            .doc(user.uid)
            .collection('addresses')
            .doc(addr.id);
        batch.update(ref, {'isSelected': false});
      }
    }

    batch.set(newRef, {
      'label': label,
      'street': street,
      'area': area,
      'phone': phone,
      'isSelected': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateAddress({
    required String id,
    required String label,
    required String street,
    required String area,
    required String phone,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _firestore
        .collection(FirestorePaths.users)
        .doc(user.uid)
        .collection('addresses')
        .doc(id)
        .update({
          'label': label,
          'street': street,
          'area': area,
          'phone': phone,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> deleteAddress(String id) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _firestore
        .collection(FirestorePaths.users)
        .doc(user.uid)
        .collection('addresses')
        .doc(id)
        .delete();
  }
}

final deliveryAddressNotifierProvider = Provider<DeliveryAddressNotifier>((
  ref,
) {
  return DeliveryAddressNotifier();
});

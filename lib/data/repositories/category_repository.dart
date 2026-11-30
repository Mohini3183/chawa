import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../models/category_model.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(firestore: FirebaseFirestore.instance);
});

final allCategoriesStreamProvider = StreamProvider.autoDispose<List<CategoryModel>>((ref) {
  return ref.watch(categoryRepositoryProvider).streamAllCategories();
});


class CategoryRepository {
  final FirebaseFirestore _firestore;

  CategoryRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  Future<Result<List<CategoryModel>>> getCategories() async {
    try {
      final snapshot = await _firestore
          .collection(FirestorePaths.categories)
          .get();

      final categories = snapshot.docs
          .map((doc) => CategoryModel.fromMap(doc.data(), docId: doc.id))
          .where((c) => c.isActive)
          .toList();

      categories.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

      return Result.success(categories);
    } catch (e) {
      return Result.failure('Failed to load categories: $e');
    }
  }

  Stream<List<CategoryModel>> streamAllCategories() {
    return _firestore
        .collection(FirestorePaths.categories)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => CategoryModel.fromMap(doc.data(), docId: doc.id))
              .toList();
          list.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
          return list;
        });
  }

  Future<Result<void>> createCategory(CategoryModel category) async {
    try {
      await _firestore
          .collection(FirestorePaths.categories)
          .add(category.toMap());
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to create category: $e');
    }
  }

  Future<Result<void>> updateCategory(CategoryModel category) async {
    try {
      await _firestore
          .collection(FirestorePaths.categories)
          .doc(category.id)
          .update(category.toMap());
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to update category: $e');
    }
  }

  Future<Result<void>> deleteCategory(String id) async {
    try {
      await _firestore.collection(FirestorePaths.categories).doc(id).delete();
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to delete category: $e');
    }
  }

  /// Curated canonical categories catalogue following Apple HIG and Bangladesh commerce
  static const List<Map<String, dynamic>> canonicalCategoryData = [
    {
      'id': 'cat_electronics',
      'nameEn': 'Electronics & Tech',
      'nameBn': 'ইলেকট্রনিক্স ও প্রযুক্তি',
      'slug': 'electronics',
      'iconUrl': 'electronics',
      'displayOrder': 1,
    },
    {
      'id': 'cat_fashion',
      'nameEn': 'Fashion & Apparel',
      'nameBn': 'ফ্যাশন ও পোশাক',
      'slug': 'fashion',
      'iconUrl': 'fashion',
      'displayOrder': 2,
    },
    {
      'id': 'cat_groceries',
      'nameEn': 'Groceries & Food',
      'nameBn': 'মুদি ও খাবার',
      'slug': 'groceries',
      'iconUrl': 'groceries',
      'displayOrder': 3,
    },
    {
      'id': 'cat_beauty',
      'nameEn': 'Beauty & Health',
      'nameBn': 'রূপচর্চা ও স্বাস্থ্য',
      'slug': 'beauty',
      'iconUrl': 'beauty',
      'displayOrder': 4,
    },
    {
      'id': 'cat_home',
      'nameEn': 'Home & Living',
      'nameBn': 'বাড়ি ও আসবাবপত্র',
      'slug': 'home',
      'iconUrl': 'home',
      'displayOrder': 5,
    },
    {
      'id': 'cat_sports',
      'nameEn': 'Sports & Outdoors',
      'nameBn': 'খেলাধুলা ও আউটডোর',
      'slug': 'sports',
      'iconUrl': 'sports',
      'displayOrder': 6,
    },
    {
      'id': 'cat_books',
      'nameEn': 'Books & Stationery',
      'nameBn': 'বই ও স্টেশনারি',
      'slug': 'books',
      'iconUrl': 'books',
      'displayOrder': 7,
    },
    {
      'id': 'cat_kids',
      'nameEn': 'Baby, Kids & Toys',
      'nameBn': 'শিশু ও খেলনা',
      'slug': 'kids',
      'iconUrl': 'kids',
      'displayOrder': 8,
    },
    {
      'id': 'cat_auto',
      'nameEn': 'Motors & Automotive',
      'nameBn': 'মোটর ও অটোমোবাইল',
      'slug': 'auto',
      'iconUrl': 'auto',
      'displayOrder': 9,
    },
    {
      'id': 'cat_jewelry',
      'nameEn': 'Jewelry & Watches',
      'nameBn': 'গহনা ও ঘড়ি',
      'slug': 'jewelry',
      'iconUrl': 'jewelry',
      'displayOrder': 10,
    },
    {
      'id': 'cat_pets',
      'nameEn': 'Pet Supplies',
      'nameBn': 'পোষা প্রাণীর যত্ন',
      'slug': 'pets',
      'iconUrl': 'pets',
      'displayOrder': 11,
    },
    {
      'id': 'cat_gaming',
      'nameEn': 'Gaming & Consoles',
      'nameBn': 'গেমিং ও কনসোল',
      'slug': 'gaming',
      'iconUrl': 'gaming',
      'displayOrder': 12,
    },
    {
      'id': 'cat_pharmacy',
      'nameEn': 'Health & Pharmacy',
      'nameBn': 'ফার্মেসি ও ঔষধ',
      'slug': 'pharmacy',
      'iconUrl': 'pharmacy',
      'displayOrder': 13,
    },
    {
      'id': 'cat_tools',
      'nameEn': 'Hardware & Tools',
      'nameBn': 'হার্ডওয়্যার ও যন্ত্রপাতি',
      'slug': 'tools',
      'iconUrl': 'tools',
      'displayOrder': 14,
    },
    {
      'id': 'cat_gifts',
      'nameEn': 'Gifts & Crafts',
      'nameBn': 'উপহার ও ক্রাফট',
      'slug': 'gifts',
      'iconUrl': 'gifts',
      'displayOrder': 15,
    },
    {
      'id': 'cat_music',
      'nameEn': 'Audio & Music',
      'nameBn': 'অডিও ও মিউজিক',
      'slug': 'music',
      'iconUrl': 'music',
      'displayOrder': 16,
    },
    {
      'id': 'cat_bags',
      'nameEn': 'Bags & Luggage',
      'nameBn': 'ব্যাগ ও লাগেজ',
      'slug': 'bags',
      'iconUrl': 'bags',
      'displayOrder': 17,
    },
    {
      'id': 'cat_footwear',
      'nameEn': 'Shoes & Footwear',
      'nameBn': 'জুতো ও পাদুকা',
      'slug': 'footwear',
      'iconUrl': 'footwear',
      'displayOrder': 18,
    },
  ];

  /// Deploys all 18 curated default categories into Cloud Firestore.
  Future<Result<int>> deployDefaultCategories({bool overwrite = false}) async {
    try {
      final batch = _firestore.batch();
      int count = 0;

      for (final item in canonicalCategoryData) {
        final id = item['id'] as String;
        final nameEn = item['nameEn'] as String;
        final nameBn = item['nameBn'] as String;
        final slug = item['slug'] as String;
        final iconUrl = item['iconUrl'] as String;
        final displayOrder = item['displayOrder'] as int;

        final tokens = <String>{
          ...nameEn.toLowerCase().split(RegExp(r'\s+')),
          ...nameBn.toLowerCase().split(RegExp(r'\s+')),
          slug.toLowerCase(),
        };

        final data = {
          'id': id,
          'nameEn': nameEn,
          'nameBn': nameBn,
          'slug': slug,
          'parentId': null,
          'iconUrl': iconUrl,
          'isActive': true,
          'displayOrder': displayOrder,
          'searchTokens': tokens.where((t) => t.isNotEmpty).toList(),
        };

        final docRef = _firestore.collection(FirestorePaths.categories).doc(id);
        batch.set(docRef, data, SetOptions(merge: !overwrite));
        count++;
      }

      await batch.commit();
      return Result.success(count);
    } catch (e) {
      return Result.failure('Failed to deploy categories: $e');
    }
  }
}

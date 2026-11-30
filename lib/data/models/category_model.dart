/// Category model: `categories/{categoryId}`
class CategoryModel {
  final String id;
  final String nameEn;
  final String nameBn;
  final String slug;
  final String? parentId;
  final String? iconUrl;
  final bool isActive;
  final int displayOrder;
  final List<String> searchTokens;

  const CategoryModel({
    required this.id,
    required this.nameEn,
    this.nameBn = '',
    required this.slug,
    this.parentId,
    this.iconUrl,
    this.isActive = true,
    this.displayOrder = 0,
    this.searchTokens = const [],
  });

  bool get isSubcategory => parentId != null && parentId!.isNotEmpty;

  String name(String locale) =>
      locale == 'bn' && nameBn.isNotEmpty ? nameBn : nameEn;

  factory CategoryModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return CategoryModel(
      id: docId ?? map['id'] as String? ?? '',
      nameEn: map['nameEn'] as String? ?? '',
      nameBn: map['nameBn'] as String? ?? '',
      slug: map['slug'] as String? ?? '',
      parentId: map['parentId'] as String?,
      iconUrl: map['iconUrl'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      displayOrder: map['displayOrder'] as int? ?? 0,
      searchTokens:
          (map['searchTokens'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nameEn': nameEn,
      'nameBn': nameBn,
      'slug': slug,
      'parentId': parentId,
      'iconUrl': iconUrl,
      'isActive': isActive,
      'displayOrder': displayOrder,
      'searchTokens': searchTokens,
    };
  }

  CategoryModel copyWith({
    String? id,
    String? nameEn,
    String? nameBn,
    String? slug,
    String? parentId,
    String? iconUrl,
    bool? isActive,
    int? displayOrder,
    List<String>? searchTokens,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      nameEn: nameEn ?? this.nameEn,
      nameBn: nameBn ?? this.nameBn,
      slug: slug ?? this.slug,
      parentId: parentId ?? this.parentId,
      iconUrl: iconUrl ?? this.iconUrl,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      searchTokens: searchTokens ?? this.searchTokens,
    );
  }
}

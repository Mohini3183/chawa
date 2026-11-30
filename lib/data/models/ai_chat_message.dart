import '../models/product_model.dart';

enum AiChatRole { user, assistant }

/// Represents a single message bubble in the Chawa AI Search & Concierge conversation.
class AiChatMessage {
  final String id;
  final AiChatRole role;
  final String text;
  final List<ProductModel> products;
  final List<String> suggestedFollowUps;
  final DateTime createdAt;

  AiChatMessage({
    required this.id,
    required this.role,
    required this.text,
    this.products = const [],
    this.suggestedFollowUps = const [],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  AiChatMessage copyWith({
    String? id,
    AiChatRole? role,
    String? text,
    List<ProductModel>? products,
    List<String>? suggestedFollowUps,
    DateTime? createdAt,
  }) {
    return AiChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      text: text ?? this.text,
      products: products ?? this.products,
      suggestedFollowUps: suggestedFollowUps ?? this.suggestedFollowUps,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'role': role.name,
      'text': text,
      'products': products.map((p) {
        final map = p.toMap();
        map['createdAt'] = p.createdAt.toIso8601String();
        map.remove('updatedAt');
        return map;
      }).toList(),
      'suggestedFollowUps': suggestedFollowUps,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AiChatMessage.fromMap(Map<String, dynamic> map) {
    return AiChatMessage(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      role: map['role'] == 'user' ? AiChatRole.user : AiChatRole.assistant,
      text: map['text']?.toString() ?? '',
      products: (map['products'] as List<dynamic>?)
              ?.map((e) => ProductModel.fromMap(
                    Map<String, dynamic>.from(e as Map),
                    docId: e['id']?.toString() ?? '',
                  ))
              .toList() ??
          [],
      suggestedFollowUps: (map['suggestedFollowUps'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toMap();
  factory AiChatMessage.fromJson(Map<String, dynamic> json) =>
      AiChatMessage.fromMap(json);
}

/// Represents a persistent AI Chat conversation session.
class AiChatSession {
  final String id;
  String title;
  DateTime updatedAt;
  final DateTime createdAt;

  AiChatSession({
    required this.id,
    required this.title,
    DateTime? updatedAt,
    DateTime? createdAt,
  })  : updatedAt = updatedAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AiChatSession.fromMap(Map<String, dynamic> map) {
    return AiChatSession(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: map['title']?.toString() ?? 'New Chat',
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toMap();
  factory AiChatSession.fromJson(Map<String, dynamic> json) =>
      AiChatSession.fromMap(json);
}

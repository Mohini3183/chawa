import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../models/chat_model.dart';
import '../models/user_model.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(firestore: FirebaseFirestore.instance);
});

class ChatRepository {
  final FirebaseFirestore _firestore;

  ChatRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  /// Stream all chat threads for a given user
  Stream<List<ChatThreadModel>> getUserThreads(String userId) {
    return _firestore
        .collection(FirestorePaths.conversations)
        .where('participantIds', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          final threads = snapshot.docs
              .map((doc) => ChatThreadModel.fromMap(doc.data(), docId: doc.id))
              .toList();
          threads.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return threads;
        });
  }

  /// Stream a single thread document
  Stream<ChatThreadModel?> getThreadStream(String threadId) {
    return _firestore
        .collection(FirestorePaths.conversations)
        .doc(threadId)
        .snapshots()
        .map((doc) {
          if (!doc.exists || doc.data() == null) return null;
          return ChatThreadModel.fromMap(doc.data()!, docId: doc.id);
        });
  }

  /// Get a single thread document once
  Future<Result<ChatThreadModel?>> getThread(String threadId) async {
    try {
      final doc = await _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId)
          .get();
      if (!doc.exists || doc.data() == null) return Result.success(null);
      return Result.success(ChatThreadModel.fromMap(doc.data()!, docId: doc.id));
    } catch (e) {
      return Result.failure('Failed to load thread: $e');
    }
  }

  /// Stream messages for a specific thread
  Stream<List<ChatMessageModel>> getMessages(String threadId) {
    return _firestore
        .collection(FirestorePaths.conversations)
        .doc(threadId)
        .collection('messages')
        .orderBy(
          'createdAt',
          descending: true,
        ) // Newest first (for reverse ListView)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ChatMessageModel.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  /// Create a new thread or return existing
  Future<Result<String>> createOrGetThread(
    UserModel currentUser,
    UserModel otherUser,
  ) async {
    return createOrGetThreadWithContext(
      currentUserId: currentUser.uid,
      currentUserName: currentUser.fullName,
      currentUserRole: currentUser.role.name,
      otherUserId: otherUser.uid,
      otherUserName: otherUser.fullName,
      otherUserRole: otherUser.role.name,
      otherUserPhone: otherUser.phoneDisplay,
    );
  }

  /// Create a new thread or return existing using string IDs and names
  Future<Result<String>> createOrGetThreadById({
    required String currentUserId,
    required String currentUserName,
    required String otherUserId,
    required String otherUserName,
    String otherUserRole = '',
    String otherUserPhone = '',
    String contextType = 'general',
    String? contextId,
    Map<String, dynamic>? contextMetadata,
  }) async {
    return createOrGetThreadWithContext(
      currentUserId: currentUserId,
      currentUserName: currentUserName,
      currentUserRole: 'customer',
      otherUserId: otherUserId,
      otherUserName: otherUserName,
      otherUserRole: otherUserRole,
      otherUserPhone: otherUserPhone,
      contextType: contextType,
      contextId: contextId,
      contextMetadata: contextMetadata,
    );
  }

  /// Rich thread initialization with business context (e.g. order delivery, product inquiry, or shop inquiry)
  Future<Result<String>> createOrGetThreadWithContext({
    required String currentUserId,
    required String currentUserName,
    required String currentUserRole,
    required String otherUserId,
    required String otherUserName,
    required String otherUserRole,
    String otherUserPhone = '',
    String contextType = 'general',
    String? contextId,
    Map<String, dynamic>? contextMetadata,
  }) async {
    try {
      final cleanCurrentUserId = currentUserId.trim();
      var resolvedOtherUserId = otherUserId.trim();
      var resolvedOtherUserName = otherUserName.trim();
      var resolvedOtherUserRole = otherUserRole.trim();
      var resolvedOtherPhone = otherUserPhone.trim();

      if (cleanCurrentUserId.isEmpty || resolvedOtherUserId.isEmpty) {
        return Result.failure('Invalid chat participants: User IDs cannot be empty.');
      }

      // Robust Auto-Resolution: Check if otherUserId is a shop ID instead of a user UID.
      // If a shop document exists with this ID, resolve to the shop owner's real user UID.
      try {
        final shopDoc = await _firestore.collection(FirestorePaths.shops).doc(resolvedOtherUserId).get();
        if (shopDoc.exists && shopDoc.data() != null) {
          final shopData = shopDoc.data()!;
          final ownerUid = shopData['ownerUid']?.toString() ??
              shopData['sellerUid']?.toString() ??
              shopData['ownerId']?.toString() ??
              shopData['sellerId']?.toString() ??
              shopData['userId']?.toString();
          if (ownerUid != null && ownerUid.isNotEmpty) {
            resolvedOtherUserId = ownerUid;
            if (resolvedOtherUserRole.isEmpty) {
              resolvedOtherUserRole = 'seller';
            }
            if (resolvedOtherUserName.isEmpty ||
                resolvedOtherUserName == 'Seller' ||
                resolvedOtherUserName == 'Seller Shop') {
              resolvedOtherUserName = shopData['name']?.toString() ?? resolvedOtherUserName;
            }
            if (resolvedOtherPhone.isEmpty) {
              resolvedOtherPhone = shopData['publicPhone']?.toString() ?? '';
            }
          }
        }
      } catch (_) {
        // Continue with original ID if shop lookup is unavailable
      }

      // Secondary resolution: If this is an order context, resolve participants from the order document
      if (contextType == 'order_delivery' && contextId != null) {
        try {
          final orderDoc = await _firestore.collection(FirestorePaths.orders).doc(contextId).get();
          if (orderDoc.exists && orderDoc.data() != null) {
            final orderData = orderDoc.data()!;
            if (resolvedOtherUserRole == 'seller') {
              final sId = orderData['sellerId']?.toString();
              final shopSnap = orderData['shopSnapshot'];
              final snapOwner = (shopSnap is Map)
                  ? (shopSnap['ownerUid']?.toString() ?? shopSnap['sellerUid']?.toString())
                  : null;
              final targetUid = (snapOwner != null && snapOwner.isNotEmpty)
                  ? snapOwner
                  : (sId != null && sId.isNotEmpty ? sId : null);
              if (targetUid != null && targetUid.isNotEmpty) {
                resolvedOtherUserId = targetUid;
              }
            } else if (resolvedOtherUserRole == 'rider') {
              final rId = orderData['riderId']?.toString();
              if (rId != null && rId.isNotEmpty) {
                resolvedOtherUserId = rId;
              }
            } else if (resolvedOtherUserRole == 'customer') {
              final cId = orderData['customerId']?.toString();
              if (cId != null && cId.isNotEmpty) {
                resolvedOtherUserId = cId;
              }
            }
          }
        } catch (_) {}
      }

      // Secondary resolution: If this is a product inquiry context, resolve seller from product
      if (contextType == 'product_inquiry' && contextId != null) {
        try {
          final prodDoc = await _firestore.collection(FirestorePaths.products).doc(contextId).get();
          if (prodDoc.exists && prodDoc.data() != null) {
            final prodData = prodDoc.data()!;
            final sUid = prodData['sellerUid']?.toString();
            if (sUid != null && sUid.isNotEmpty) {
              resolvedOtherUserId = sUid;
            } else {
              final sId = prodData['shopId']?.toString();
              if (sId != null && sId.isNotEmpty) {
                final sDoc = await _firestore.collection(FirestorePaths.shops).doc(sId).get();
                if (sDoc.exists && sDoc.data() != null) {
                  final sOwner = sDoc.data()!['ownerUid']?.toString() ??
                      sDoc.data()!['sellerUid']?.toString() ??
                      sDoc.data()!['ownerId']?.toString();
                  if (sOwner != null && sOwner.isNotEmpty) {
                    resolvedOtherUserId = sOwner;
                  }
                }
              }
            }
          }
        } catch (_) {}
      }

      // Guard: Cannot chat with oneself
      if (cleanCurrentUserId == resolvedOtherUserId) {
        return Result.failure('You cannot start a conversation with yourself.');
      }

      final participants = [cleanCurrentUserId, resolvedOtherUserId]..sort();

      // Enrich metadata with explicit sellerUid, customerId, and riderId so Firestore rules and queries succeed
      final enrichedContextMetadata = Map<String, dynamic>.from(contextMetadata ?? {});
      if (currentUserRole == 'seller' || resolvedOtherUserRole == 'seller') {
        enrichedContextMetadata['sellerUid'] =
            currentUserRole == 'seller' ? cleanCurrentUserId : resolvedOtherUserId;
      }
      if (currentUserRole == 'customer' || resolvedOtherUserRole == 'customer') {
        enrichedContextMetadata['customerId'] =
            currentUserRole == 'customer' ? cleanCurrentUserId : resolvedOtherUserId;
      }
      if (currentUserRole == 'rider' || resolvedOtherUserRole == 'rider') {
        enrichedContextMetadata['riderId'] =
            currentUserRole == 'rider' ? cleanCurrentUserId : resolvedOtherUserId;
      }

      // If there is a specific order context, isolate thread per order for distinct delivery chat
      final threadId = (contextType == 'order_delivery' && contextId != null)
          ? '${participants[0]}_${participants[1]}_$contextId'
          : '${participants[0]}_${participants[1]}';

      final docRef = _firestore.collection(FirestorePaths.conversations).doc(threadId);
      final doc = await docRef.get();

      if (!doc.exists) {
        final thread = ChatThreadModel(
          id: threadId,
          participantIds: participants,
          participantDetails: {
            cleanCurrentUserId: {
              'name': currentUserName,
              'role': currentUserRole,
              'phone': '',
            },
            resolvedOtherUserId: {
              'name': resolvedOtherUserName.isNotEmpty ? resolvedOtherUserName : 'User',
              'role': resolvedOtherUserRole.isNotEmpty ? resolvedOtherUserRole : 'seller',
              'phone': resolvedOtherPhone,
            },
          },
          lastMessage: '',
          lastSenderId: '',
          lastMessageType: 'text',
          contextType: contextType,
          contextId: contextId,
          contextMetadata: enrichedContextMetadata,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await docRef.set(thread.toMap(), SetOptions(merge: true));
      } else if (enrichedContextMetadata.isNotEmpty) {
        // Merge enriched context
        await docRef.set({
          'contextType': contextType,
          'contextId': contextId,
          'contextMetadata': enrichedContextMetadata,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      return Result.success(threadId);
    } catch (e) {
      return Result.failure('Failed to initialize chat: $e');
    }
  }

  /// Send a text message
  Future<Result<void>> sendMessage(
    String threadId,
    String senderId,
    String text, {
    String senderName = '',
    String senderRole = 'customer',
  }) async {
    try {
      final messageRef = _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId)
          .collection('messages')
          .doc();
      final threadRef = _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId);

      final message = ChatMessageModel(
        id: messageRef.id,
        threadId: threadId,
        senderId: senderId,
        senderName: senderName,
        senderRole: senderRole,
        text: text,
        messageType: 'text',
        createdAt: DateTime.now(),
      );

      final batch = _firestore.batch();
      batch.set(messageRef, message.toMap());
      batch.set(threadRef, {
        'lastMessage': text,
        'lastSenderId': senderId,
        'lastMessageType': 'text',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await batch.commit();
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to send message: $e');
    }
  }

  /// Send an image message with optional caption
  Future<Result<void>> sendImageMessage({
    required String threadId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required String imageUrl,
    String caption = '',
  }) async {
    try {
      final messageRef = _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId)
          .collection('messages')
          .doc();
      final threadRef = _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId);

      final message = ChatMessageModel(
        id: messageRef.id,
        threadId: threadId,
        senderId: senderId,
        senderName: senderName,
        senderRole: senderRole,
        text: caption.isNotEmpty ? caption : '📷 Photo',
        imageUrl: imageUrl,
        messageType: 'image',
        createdAt: DateTime.now(),
      );

      final batch = _firestore.batch();
      batch.set(messageRef, message.toMap());
      batch.set(threadRef, {
        'lastMessage': caption.isNotEmpty ? '📷 $caption' : '📷 Photo',
        'lastSenderId': senderId,
        'lastMessageType': 'image',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await batch.commit();
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to send image: $e');
    }
  }

  /// Send a product inquiry card
  Future<Result<void>> sendProductInquiryCard({
    required String threadId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required Map<String, dynamic> productMetadata,
    String note = 'Inquiring about this product',
  }) async {
    try {
      final messageRef = _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId)
          .collection('messages')
          .doc();
      final threadRef = _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId);

      final message = ChatMessageModel(
        id: messageRef.id,
        threadId: threadId,
        senderId: senderId,
        senderName: senderName,
        senderRole: senderRole,
        text: note,
        messageType: 'product',
        productMetadata: productMetadata,
        createdAt: DateTime.now(),
      );

      final batch = _firestore.batch();
      batch.set(messageRef, message.toMap());
      batch.set(threadRef, {
        'lastMessage': '🏷️ ${productMetadata['title'] ?? 'Product Inquiry'}',
        'lastSenderId': senderId,
        'lastMessageType': 'product',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await batch.commit();
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to send product card: $e');
    }
  }

  /// Send an order coordination card
  Future<Result<void>> sendOrderCard({
    required String threadId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required Map<String, dynamic> orderMetadata,
    String note = 'Order details',
  }) async {
    try {
      final messageRef = _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId)
          .collection('messages')
          .doc();
      final threadRef = _firestore
          .collection(FirestorePaths.conversations)
          .doc(threadId);

      final message = ChatMessageModel(
        id: messageRef.id,
        threadId: threadId,
        senderId: senderId,
        senderName: senderName,
        senderRole: senderRole,
        text: note,
        messageType: 'order',
        orderMetadata: orderMetadata,
        createdAt: DateTime.now(),
      );

      final batch = _firestore.batch();
      batch.set(messageRef, message.toMap());
      batch.set(threadRef, {
        'lastMessage': '📦 Order #${orderMetadata['orderNumber'] ?? orderMetadata['orderId'] ?? ''}',
        'lastSenderId': senderId,
        'lastMessageType': 'order',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await batch.commit();
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to send order card: $e');
    }
  }
}



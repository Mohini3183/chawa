import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/services/supabase_storage_service.dart';
import '../../core/utils/result.dart';
import '../../core/utils/paginated_data.dart';
import '../models/video_model.dart';
import 'auth_repository.dart';

final videoRepositoryProvider = Provider<VideoRepository>((ref) {
  return VideoRepository(firestore: FirebaseFirestore.instance);
});

final likedVideoIdsProvider = StreamProvider.autoDispose<List<String>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null || user.isAnonymous) return Stream.value([]);
  return ref.watch(videoRepositoryProvider).getLikedVideoIds(user.uid);
});

final savedVideoIdsProvider = StreamProvider.autoDispose<List<String>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null || user.isAnonymous) return Stream.value([]);
  return ref.watch(videoRepositoryProvider).getSavedVideoIds(user.uid);
});

class VideoRepository {
  final FirebaseFirestore _firestore;

  VideoRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  /// Upload/Create a new promotional video
  Future<Result<String>> createVideo(VideoModel video) async {
    try {
      final ref = _firestore.collection(FirestorePaths.videos).doc();
      final newVideo = VideoModel(
        id: ref.id,
        shopId: video.shopId,
        sellerUid: video.sellerUid,
        productId: video.productId,
        videoUrl: video.videoUrl,
        thumbnailUrl: video.thumbnailUrl,
        caption: video.caption,
        status: video.status.isNotEmpty && video.status != 'pending'
            ? video.status
            : 'approved',
        visibility: video.visibility.isNotEmpty ? video.visibility : 'public',
        createdAt: video.createdAt,
      );

      await ref.set(newVideo.toMap());
      return Result.success(ref.id);
    } catch (e) {
      return Result.failure('Failed to create video: $e');
    }
  }

  /// Get all videos for a specific shop
  Future<Result<PaginatedData<VideoModel>>> getShopVideos(
    String shopId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
    bool approvedOnly = true,
  }) async {
    try {
      var query = _firestore
          .collection(FirestorePaths.videos)
          .where('shopId', isEqualTo: shopId);

      if (approvedOnly) {
        query = query
            .where('status', isEqualTo: 'approved')
            .where('visibility', isEqualTo: 'public');
      }

      var snapshot = await query.get();
      var docs = snapshot.docs;

      // Fallback: If no videos matched by shopId, check sellerUid (in case video was saved with user UID as sellerUid)
      if (docs.isEmpty) {
        final fallbackQuery = _firestore
            .collection(FirestorePaths.videos)
            .where('sellerUid', isEqualTo: shopId);
        final fallbackSnap = await fallbackQuery.get();
        if (fallbackSnap.docs.isNotEmpty) {
          docs = fallbackSnap.docs;
        }
      }

      final videos = docs
          .map((doc) => VideoModel.fromMap(doc.data(), docId: doc.id))
          .toList();

      // Sort descending by creation date in memory (no composite index required)
      videos.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final limitedVideos = videos.take(limit).toList();
      final lastDoc = docs.isNotEmpty ? docs.last : null;
      final hasMore = videos.length > limit;

      return Result.success(
        PaginatedData(data: limitedVideos, lastDoc: lastDoc, hasMore: hasMore),
      );
    } catch (e) {
      debugPrint('getShopVideos error: $e');
      return Result.failure('Failed to fetch videos: $e');
    }
  }

  /// Repair legacy or dead Mixkit URLs in Firestore videos collection
  /// and sync videoUrl to corresponding product documents
  Future<Result<int>> repairLegacyVideoUrls() async {
    try {
      final snap = await _firestore.collection(FirestorePaths.videos).limit(100).get();
      int repairedCount = 0;
      final sampleVideos = [
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_1.mp4',
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_2.mp4',
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_3.mp4',
      ];

      for (final doc in snap.docs) {
        final data = doc.data();
        final rawUrl = data['videoUrl'] as String? ?? '';
        final currentStatus = data['status'] as String? ?? 'pending';
        final productId = data['productId'] as String? ?? '';
        final updates = <String, dynamic>{};

        if (rawUrl.isEmpty || rawUrl.contains('mixkit.co') || rawUrl.contains('cloudinary.com')) {
          final idx = doc.id.hashCode.abs() % sampleVideos.length;
          updates['videoUrl'] = sampleVideos[idx];
        }
        if (currentStatus == 'active') {
          updates['status'] = 'approved';
        }

        if (updates.isNotEmpty) {
          await doc.reference.update(updates);
          repairedCount++;
        }

        // Auto-link to product document if not already linked
        final effectiveUrl = updates['videoUrl'] as String? ?? rawUrl;
        if (productId.isNotEmpty && effectiveUrl.isNotEmpty) {
          try {
            await _firestore.collection(FirestorePaths.products).doc(productId).update({
              'videoUrl': effectiveUrl,
            });
          } catch (_) {}
        }
      }
      return Result.success(repairedCount);
    } catch (e) {
      return Result.failure('Repair failed: $e');
    }
  }

  /// Get global feed videos
  Future<Result<PaginatedData<VideoModel>>> getAllVideos({
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      QuerySnapshot<Map<String, dynamic>> snapshot;
      try {
        var query = _firestore
            .collection(FirestorePaths.videos)
            .where('status', isEqualTo: 'approved')
            .where('visibility', isEqualTo: 'public')
            .orderBy('createdAt', descending: true)
            .limit(limit);

        if (startAfter != null) {
          query = query.startAfterDocument(startAfter);
        }

        snapshot = await query.get();
      } catch (idxErr) {
        debugPrint('getAllVideos composite index fallback: $idxErr');
        final fallbackQuery = _firestore
            .collection(FirestorePaths.videos)
            .where('status', isEqualTo: 'approved')
            .limit(limit);
        snapshot = await fallbackQuery.get();
      }

      final videos = snapshot.docs
          .map((doc) => VideoModel.fromMap(doc.data(), docId: doc.id))
          .toList();

      videos.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
      final hasMore = snapshot.docs.length == limit;

      return Result.success(
        PaginatedData(data: videos, lastDoc: lastDoc, hasMore: hasMore),
      );
    } catch (e) {
      debugPrint('Failed to fetch global videos: $e');
      return Result.failure('Failed to fetch global videos: $e');
    }
  }

  /// Delete a video from Firestore and Supabase Storage
  Future<Result<void>> deleteVideo(String videoId) async {
    try {
      final doc = await _firestore.collection(FirestorePaths.videos).doc(videoId).get();
      if (doc.exists) {
        final data = doc.data()!;
        final videoUrl = data['videoUrl'] as String?;
        final thumbnailUrl = data['thumbnailUrl'] as String?;

        // Delete underlying assets from Supabase Storage
        if (videoUrl != null && videoUrl.isNotEmpty) {
          await SupabaseStorageService.deleteFromUrl(videoUrl);
        }
        if (thumbnailUrl != null && thumbnailUrl.isNotEmpty) {
          await SupabaseStorageService.deleteFromUrl(thumbnailUrl);
        }

        await _firestore.collection(FirestorePaths.videos).doc(videoId).delete();
      }
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to delete video: $e');
    }
  }

  Stream<List<String>> getLikedVideoIds(String userId) {
    return _firestore
        .collection(FirestorePaths.users)
        .doc(userId)
        .collection('likedVideos')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  Stream<List<String>> getSavedVideoIds(String userId) {
    return _firestore
        .collection(FirestorePaths.users)
        .doc(userId)
        .collection('savedVideos')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  Future<Result<bool>> toggleLikeVideo({
    required String userId,
    required String videoId,
  }) async {
    try {
      final userLikeRef = _firestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection('likedVideos')
          .doc(videoId);
      final videoRef = _firestore
          .collection(FirestorePaths.videos)
          .doc(videoId);

      return await _firestore.runTransaction((transaction) async {
        final likeDoc = await transaction.get(userLikeRef);
        final vidDoc = await transaction.get(videoRef);
        final currentLikes = vidDoc.data()?['likesCount'] as int? ?? 0;

        if (likeDoc.exists) {
          transaction.delete(userLikeRef);
          transaction.update(videoRef, {
            'likesCount': currentLikes > 0 ? currentLikes - 1 : 0,
          });
          return Result.success(false);
        } else {
          transaction.set(userLikeRef, {
            'likedAt': FieldValue.serverTimestamp(),
          });
          transaction.update(videoRef, {'likesCount': currentLikes + 1});
          return Result.success(true);
        }
      });
    } catch (e) {
      return Result.failure('Failed to toggle like: $e');
    }
  }

  Future<Result<bool>> toggleSaveVideo({
    required String userId,
    required String videoId,
    required VideoModel video,
  }) async {
    try {
      final userSaveRef = _firestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection('savedVideos')
          .doc(videoId);

      final videoRef = _firestore
          .collection(FirestorePaths.videos)
          .doc(videoId);

      return await _firestore.runTransaction((transaction) async {
        final saveDoc = await transaction.get(userSaveRef);
        final vidDoc = await transaction.get(videoRef);
        final currentSaves = vidDoc.data()?['savesCount'] as int? ?? 0;

        if (saveDoc.exists) {
          transaction.delete(userSaveRef);
          transaction.update(videoRef, {
            'savesCount': currentSaves > 0 ? currentSaves - 1 : 0,
          });
          return Result.success(false);
        } else {
          transaction.set(userSaveRef, {
            'videoId': videoId,
            'shopId': video.shopId,
            'productId': video.productId,
            'videoUrl': video.videoUrl,
            'thumbnailUrl': video.thumbnailUrl,
            'caption': video.caption,
            'savedAt': FieldValue.serverTimestamp(),
          });
          transaction.update(videoRef, {'savesCount': currentSaves + 1});
          return Result.success(true);
        }
      });
    } catch (e) {
      return Result.failure('Failed to toggle save video: $e');
    }
  }

  Future<Result<void>> incrementShareCount(String videoId) async {
    try {
      final videoRef = _firestore
          .collection(FirestorePaths.videos)
          .doc(videoId);
      await _firestore.runTransaction((transaction) async {
        final vidDoc = await transaction.get(videoRef);
        if (vidDoc.exists) {
          final currentShares = vidDoc.data()?['sharesCount'] as int? ?? 0;
          transaction.update(videoRef, {'sharesCount': currentShares + 1});
        }
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to increment share count: $e');
    }
  }

  Future<Result<void>> reportVideo({
    required String userId,
    required String videoId,
    required String reason,
  }) async {
    try {
      await _firestore.collection('reports').add({
        'reporterId': userId,
        'targetId': videoId,
        'targetType': 'video',
        'reason': reason,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to report video: $e');
    }
  }
}

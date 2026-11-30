import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/services/supabase_storage_service.dart';

class VideoModel {
  final String id;
  final String shopId;
  final String productId;
  final String videoUrl;
  final String thumbnailUrl;
  final String caption;
  final int likesCount;
  final int viewsCount;
  final int savesCount;
  final int sharesCount;
  final String status;
  final String visibility;
  final String sellerUid;
  final DateTime createdAt;

  const VideoModel({
    required this.id,
    required this.shopId,
    required this.productId,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.caption,
    this.likesCount = 0,
    this.viewsCount = 0,
    this.savesCount = 0,
    this.sharesCount = 0,
    this.status = 'pending', // R3-019 mapping
    this.visibility = 'public',
    required this.sellerUid,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'shopId': shopId,
      'productId': productId,
      'videoUrl': videoUrl,
      'thumbnailUrl': thumbnailUrl,
      'caption': caption,
      // Engagement fields stripped per R4-010
      'status': status,
      'visibility': visibility,
      'sellerUid': sellerUid,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory VideoModel.fromMap(
    Map<String, dynamic> map, {
    required String docId,
  }) {
    String rawUrl = map['videoUrl'] as String? ?? '';
    if (rawUrl.isEmpty || rawUrl.contains('mixkit.co') || rawUrl.contains('cloudinary.com')) {
      final sampleVideos = [
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_1.mp4',
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_2.mp4',
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_3.mp4',
      ];
      final index = docId.hashCode.abs() % sampleVideos.length;
      rawUrl = sampleVideos[index];
    }

    String rawThumb = map['thumbnailUrl'] as String? ?? '';
    if (rawThumb.isEmpty) {
      rawThumb = 'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?auto=format&fit=crop&w=600&q=80';
    }

    return VideoModel(
      id: docId,
      shopId: map['shopId'] as String? ?? '',
      productId: map['productId'] as String? ?? '',
      videoUrl: rawUrl,
      thumbnailUrl: rawThumb,
      caption: map['caption'] as String? ?? '',
      likesCount: map['likesCount'] as int? ?? 0,
      viewsCount: map['viewsCount'] as int? ?? 0,
      savesCount: map['savesCount'] as int? ?? 0,
      sharesCount: map['sharesCount'] as int? ?? 0,
      status: map['status'] as String? ?? 'pending',
      visibility: map['visibility'] as String? ?? 'public',
      sellerUid:
          map['sellerUid'] as String? ?? (map['shopId'] as String? ?? ''),
      createdAt: _parseTimestamp(map['createdAt']),
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}


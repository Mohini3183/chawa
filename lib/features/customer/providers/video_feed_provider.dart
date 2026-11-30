import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/video_model.dart';
import '../../../data/repositories/video_repository.dart';

/// Fetches the global video feed for customers
final globalVideoFeedProvider = FutureProvider<List<VideoModel>>((ref) async {
  final repo = ref.watch(videoRepositoryProvider);
  final result = await repo.getAllVideos();

  if (result.isFailure) throw Exception(result.error);
  return result.value!.data;
});

class VideoMuteNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void toggle() => state = !state;
}

/// Global mute state for video feed playback
final videoMuteProvider = NotifierProvider<VideoMuteNotifier, bool>(() {
  return VideoMuteNotifier();
});

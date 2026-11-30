import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/services/supabase_storage_service.dart';
import '../../../data/models/video_model.dart';
import '../providers/video_feed_provider.dart';
import '../../../core/widgets/app_image.dart';

/// C29: Video Player Item
/// Manages the initialization, playback, and disposal of a video player for the feed.
class VideoPlayerItem extends ConsumerStatefulWidget {
  final VideoModel video;

  const VideoPlayerItem({super.key, required this.video});

  @override
  ConsumerState<VideoPlayerItem> createState() => _VideoPlayerItemState();
}

class _VideoPlayerItemState extends ConsumerState<VideoPlayerItem> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    final rawUrl = widget.video.videoUrl.trim();
    final fallbackUrl = SupabaseStorageService.getFreeSampleVideoUrl();

    // Prefer effectiveUrl or fallback directly if known non-CORS/problematic host
    final effectiveUrl = (rawUrl.isEmpty ||
            rawUrl.contains('mixkit.co') ||
            rawUrl.contains('cloudinary.com') ||
            rawUrl.contains('pexels.com'))
        ? fallbackUrl
        : rawUrl;

    bool success = await _tryInitializeUrl(effectiveUrl);
    if (!success && effectiveUrl != fallbackUrl) {
      debugPrint('Retrying with CORS-compliant fallback video: $fallbackUrl');
      success = await _tryInitializeUrl(fallbackUrl);
    }

    if (!success && mounted) {
      setState(() {
        _hasError = true;
        _isInitialized = false;
      });
    }
  }

  Future<bool> _tryInitializeUrl(String url) async {
    try {
      final oldController = _controller;
      _controller = null;
      await oldController?.dispose();

      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      _controller = controller;
      await controller.initialize();
      await controller.setLooping(true);

      final isMuted = ref.read(videoMuteProvider);
      await controller.setVolume(isMuted ? 0.0 : 1.0);

      try {
        await controller.play();
      } catch (playErr) {
        debugPrint('Autoplay postponed: $playErr');
      }

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _hasError = false;
        });
      }
      return true;
    } catch (e) {
      debugPrint('Video initialization failed for $url: $e');
      return false;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  void _togglePlayPause() {
    final controller = _controller;
    if (!_isInitialized || controller == null) return;

    setState(() {
      if (controller.value.isPlaying) {
        controller.pause();
      } else {
        controller.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMuted = ref.watch(videoMuteProvider);
    final controller = _controller;

    if (_isInitialized && controller != null) {
      controller.setVolume(isMuted ? 0.0 : 1.0);
    }

    if (_hasError) {
      return Stack(
        fit: StackFit.expand,
        children: [
          AppImage(widget.video.thumbnailUrl, fit: BoxFit.cover),
          Container(color: Colors.black45),
          Center(
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: IconButton(
                iconSize: 48,
                icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                onPressed: () {
                  setState(() {
                    _hasError = false;
                    _isInitialized = false;
                  });
                  _initializePlayer();
                },
              ),
            ),
          ),
        ],
      );
    }

    if (!_isInitialized || controller == null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          AppImage(widget.video.thumbnailUrl, fit: BoxFit.cover),
          const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: _togglePlayPause,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: controller.value.size.width,
              height: controller.value.size.height,
              child: VideoPlayer(controller),
            ),
          ),

          // Play icon overlay when paused
          if (!controller.value.isPlaying)
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

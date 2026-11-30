import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'chawa_skeleton.dart';

class AppImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? errorWidget;
  final double borderRadius;

  const AppImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
    this.borderRadius = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (url == null || url!.isEmpty) {
      content = errorWidget ?? _buildDefaultError();
    } else if (url!.startsWith('data:image')) {
      content = _buildBase64Image();
    } else if (url!.startsWith('assets/')) {
      content = Image.asset(
        url!,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) =>
            errorWidget ?? _buildDefaultError(),
      );
    } else {
      content = CachedNetworkImage(
        imageUrl: url!,
        fit: fit,
        width: width,
        height: height,
        fadeInDuration: const Duration(milliseconds: 250),
        placeholder: (context, url) => placeholder ?? _buildDefaultPlaceholder(),
        errorWidget: (context, url, error) => errorWidget ?? _buildDefaultError(),
      );
    }

    if (borderRadius > 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: content,
      );
    }
    return content;
  }

  Widget _buildBase64Image() {
    try {
      final base64String = url!.split(',').last;
      final bytes = base64Decode(base64String);
      return Image.memory(
        bytes,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) =>
            errorWidget ?? _buildDefaultError(),
      );
    } catch (e) {
      return errorWidget ?? _buildDefaultError();
    }
  }

  Widget _buildDefaultPlaceholder() {
    return ChawaSkeleton(
      width: width ?? double.infinity,
      height: height ?? double.infinity,
      borderRadius: borderRadius,
    );
  }

  Widget _buildDefaultError() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.withValues(alpha: 0.1),
      child: const Center(
        child: Icon(Icons.image_not_supported_outlined, color: Colors.grey, size: 24),
      ),
    );
  }
}

/// 1x1 transparent PNG bytes for safe non-crashing fallback
final Uint8List _kTransparentImage = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// Helper function to return the correct ImageProvider (Memory, Asset, or Network).
/// Always returns a safe non-crashing ImageProvider even if url is null, empty, or malformed.
ImageProvider appImageProvider(String? url) {
  if (url == null || url.trim().isEmpty) {
    return MemoryImage(_kTransparentImage);
  }
  final clean = url.trim();
  if (clean.startsWith('data:image')) {
    try {
      final base64String = clean.split(',').last;
      final bytes = base64Decode(base64String);
      return MemoryImage(bytes);
    } catch (_) {
      return MemoryImage(_kTransparentImage);
    }
  }
  if (clean.startsWith('assets/')) {
    return AssetImage(clean);
  }
  return CachedNetworkImageProvider(clean);
}

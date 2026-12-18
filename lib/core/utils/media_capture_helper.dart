import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/connectivity_service.dart';
import '../../services/supabase_service.dart';

/// Shared helper for optional device GPS capture and camera/gallery photo
/// selection with graceful permission handling and offline tag fallback.
class MediaCaptureHelper {
  MediaCaptureHelper._();

  static final ImagePicker _picker = ImagePicker();

  /// Captures the current device GPS position via [Geolocator], handling
  /// service/permission checks and showing a user-friendly message on failure.
  static Future<Position?> captureCurrentGps(BuildContext context) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Location services are disabled. Please enable GPS or enter coordinates manually.',
              ),
            ),
          );
        }
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Location permission denied. You can still enter coordinates manually.',
              ),
            ),
          );
        }
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unable to fetch GPS automatically ($e). Please enter coordinates manually.',
            ),
          ),
        );
      }
      return null;
    }
  }

  /// Prompts the user to take a photo with the camera or pick one from the
  /// gallery, returning the local file path (or an offline tag if the current
  /// platform does not support camera/gallery plugins).
  static Future<String?> pickImagePath(
    BuildContext context, {
    required String fallbackPrefix,
    String? existingRef,
  }) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take Photo (Camera)'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;

    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      if (bytes.length > SupabaseService.maxImageProofBytes) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image exceeds 10 MB limit. Please choose a smaller photo.'),
            ),
          );
        }
        return null;
      }

      if (ConnectivityService.instance.isOnline &&
          SupabaseService.instance.isSignedIn) {
        try {
          final cloudRef = await SupabaseService.instance.uploadImageProof(
            bytes: bytes,
            fileName: file.name,
            folder: fallbackPrefix,
            existingRef: existingRef,
          );
          if (cloudRef != null) return cloudRef;
        } catch (e) {
          debugPrint('[MediaCaptureHelper] Cloud upload failed: $e');
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Cloud upload failed ($e); saved locally and will upload on sync.',
                ),
              ),
            );
          }
        }
      }

      return file.path;
    } catch (_) {
      final tag =
          '${fallbackPrefix}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Camera/gallery unavailable on this device; saved offline tag $tag.',
            ),
          ),
        );
      }
      return tag;
    }
  }

  /// Renders a clickable image thumbnail (local file or network URL) with a
  /// tap-to-view full-screen zoomable dialog, or an offline tag badge if the
  /// path is a placeholder tag.
  static Widget buildPhotoPreview(
    BuildContext context, {
    required String? path,
    VoidCallback? onRemove,
    bool isReadOnly = false,
  }) {
    final trimmed = path?.trim() ?? '';
    if (trimmed.isEmpty) return const SizedBox.shrink();

    final isNetwork =
        trimmed.startsWith('http://') || trimmed.startsWith('https://');
    final isCloudRef = SupabaseService.isImageProofRef(trimmed);
    final isLocalFile =
        !kIsWeb && !isNetwork && !isCloudRef && File(trimmed).existsSync();

    VoidCallback? effectiveOnRemove;
    if (onRemove != null) {
      effectiveOnRemove = () async {
        onRemove();
        if (isCloudRef) {
          final deleted = await SupabaseService.instance.deleteImageProof(
            trimmed,
          );
          if (!deleted && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Removed from form, but cloud delete failed (check Storage DELETE policy).',
                ),
              ),
            );
          }
        }
      };
    }

    if (!isNetwork && !isCloudRef && !isLocalFile) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_outlined, size: 16, color: Colors.grey.shade700),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  trimmed.split(RegExp(r'[/\\]')).last,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade800),
                ),
              ),
              if (!isReadOnly && effectiveOnRemove != null) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: effectiveOnRemove,
                  child: const Icon(Icons.close, size: 16, color: Colors.red),
                ),
              ],
            ],
          ),
        ),
      );
    }

    Widget buildImage({BoxFit fit = BoxFit.cover}) {
      if (isCloudRef) {
        return FutureBuilder<String?>(
          future: SupabaseService.instance.resolveImageProofUrl(trimmed),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final url = snapshot.data;
            if (url == null || url.isEmpty) {
              return const Center(
                child: Icon(Icons.broken_image_outlined, size: 28),
              );
            }
            return Image.network(
              url,
              fit: fit,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(Icons.broken_image_outlined, size: 28),
              ),
            );
          },
        );
      }
      if (isNetwork) {
        return Image.network(
          trimmed,
          fit: fit,
          errorBuilder: (_, _, _) =>
              const Center(child: Icon(Icons.broken_image_outlined, size: 28)),
        );
      }
      return Image.file(
        File(trimmed),
        fit: fit,
        errorBuilder: (_, _, _) =>
            const Center(child: Icon(Icons.broken_image_outlined, size: 28)),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => showFullScreenPhoto(context, trimmed),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: buildImage(fit: BoxFit.cover),
                  ),
                ),
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.zoom_in,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trimmed.split(RegExp(r'[/\\]')).last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: () => showFullScreenPhoto(context, trimmed),
                  child: const Text(
                    'Tap image to view',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1B4332),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!isReadOnly && effectiveOnRemove != null)
            IconButton(
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.red,
                size: 18,
              ),
              tooltip: 'Remove photo',
              onPressed: effectiveOnRemove,
            ),
        ],
      ),
    );
  }

  /// Opens a full-screen zoomable preview dialog for a local file, cloud ref, or URL.
  static void showFullScreenPhoto(BuildContext context, String path) {
    final isNetwork = path.startsWith('http://') || path.startsWith('https://');
    final isCloudRef = SupabaseService.isImageProofRef(path);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: isCloudRef
                    ? FutureBuilder<String?>(
                        future: SupabaseService.instance
                            .resolveImageProofUrl(path),
                        builder: (_, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const CircularProgressIndicator(
                              color: Colors.white,
                            );
                          }
                          final url = snap.data;
                          if (url == null || url.isEmpty) {
                            return const Icon(
                              Icons.broken_image_outlined,
                              color: Colors.white54,
                              size: 48,
                            );
                          }
                          return Image.network(url, fit: BoxFit.contain);
                        },
                      )
                    : isNetwork
                    ? Image.network(path, fit: BoxFit.contain)
                    : Image.file(File(path), fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

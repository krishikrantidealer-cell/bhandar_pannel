import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/repositories/bhandar_repository.dart';
import 'app_toast.dart';
import '../../models/banner_model.dart';

class ImageUploadHelper {
  static final ImagePicker _picker = ImagePicker();

  /// Opens a cross-platform file picker to select an image, uploads it to the Google Cloud Storage bucket,
  /// and returns the URL used to preview the upload.
  static Future<String?> pickAndUploadImage({
    required BuildContext context,
    String folder = 'categories',
    void Function(bool isUploading)? onLoadingStateChanged,
  }) async {
    final repository = context.read<BhandarRepository>();
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (image == null) return null;

      if (!context.mounted) return null;
      onLoadingStateChanged?.call(true);

      final bytes = await image.readAsBytes();
      final uploadedUrl = await repository.uploadImage(
        bytes: bytes,
        filename: image.name,
        folder: folder,
      );

      if (context.mounted) {
        AppToast.show(
          context,
          message: 'Image uploaded to Google Bucket: ${image.name}',
        );
      }
      return uploadedUrl;
    } catch (err) {
      if (context.mounted) {
        AppToast.show(
          context,
          message: 'Upload failed: $err',
          isError: true,
        );
      }
      return null;
    } finally {
      if (context.mounted) onLoadingStateChanged?.call(false);
    }
  }

  static Future<BannerImageUpload?> pickAndUploadBannerImage({
    required BuildContext context,
    required String placement,
    void Function(bool isUploading)? onLoadingStateChanged,
  }) async {
    final repository = context.read<BhandarRepository>();
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
      );
      if (image == null) return null;
      if (!context.mounted) return null;
      onLoadingStateChanged?.call(true);

      final bytes = await image.readAsBytes();
      final uploadedUrl = await repository.uploadBannerImage(
        bytes: bytes,
        filename: image.name,
        placement: placement,
      );

      if (context.mounted) {
        AppToast.show(
          context,
          message: 'Banner uploaded to Google Bucket: ${image.name}',
        );
      }
      return uploadedUrl;
    } catch (err) {
      if (context.mounted) {
        AppToast.show(
          context,
          message: 'Banner upload failed: $err',
          isError: true,
        );
      }
      return null;
    } finally {
      if (context.mounted) onLoadingStateChanged?.call(false);
    }
  }
}

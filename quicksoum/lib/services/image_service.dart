import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloudinary/cloudinary.dart';
import '../utils/app_config.dart';

class ImageService {
  late final Cloudinary _cloudinary;

  // Singleton pattern
  ImageService._privateConstructor() {
    _cloudinary = Cloudinary.signedConfig(
      cloudName: AppConfig.cloudinaryCloudName,
      apiKey: AppConfig.cloudinaryApiKey,
      apiSecret: AppConfig.cloudinaryApiSecret,
    );
  }

  static final ImageService instance = ImageService._privateConstructor();

  /// Upload image to Cloudinary
  /// [file] - The image file to upload
  /// [folder] - Cloudinary folder to organize images
  /// [publicId] - Custom public ID (optional)
  /// Returns CloudinaryResponse with upload details
  Future<CloudinaryResponse> uploadImage(
    File file, {
    String folder = 'quicksoum',
    String? publicId,
  }) async {
    try {
      final response = await _cloudinary.upload(
        file: file.path,
        fileBytes: file.readAsBytesSync(),
        resourceType: CloudinaryResourceType.image,
        folder: folder,
        publicId: publicId,
        progressCallback: (count, total) {
          print('Upload progress: ${(count / total * 100).round()}%');
        },
      );

      if (response.isSuccessful) {
        print('Image uploaded successfully: ${response.secureUrl}');
        return response;
      } else {
        throw Exception('Upload failed: ${response.error}');
      }
    } catch (e) {
      print('Error uploading image: $e');
      rethrow;
    }
  }

  /// Upload user logo
  Future<CloudinaryResponse> uploadUserLogo(File file, String userId) async {
    return await uploadImage(
      file,
      folder: 'quicksoum/logos',
      publicId: 'logo_$userId',
    );
  }

  /// Upload user signature
  Future<CloudinaryResponse> uploadUserSignature(
    File file,
    String userId,
  ) async {
    return await uploadImage(
      file,
      folder: 'quicksoum/signatures',
      publicId: 'signature_$userId',
    );
  }

  /// Upload quote attachment
  Future<CloudinaryResponse> uploadQuoteAttachment(
    File file,
    String userId,
    String quoteId,
  ) async {
    return await uploadImage(
      file,
      folder: 'quicksoum/quotes',
      publicId: 'quote_${quoteId}_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  /// Delete image from Cloudinary
  Future<CloudinaryResponse> deleteImage(String publicId) async {
    try {
      final response = await _cloudinary.destroy(publicId);

      if (response.isSuccessful) {
        print('Image deleted successfully: $publicId');
        return response;
      } else {
        throw Exception('Delete failed: ${response.error}');
      }
    } catch (e) {
      print('Error deleting image: $e');
      rethrow;
    }
  }

  /// Get optimized image URL (simplified version)
  String getOptimizedImageUrl(String publicId) {
    return 'https://res.cloudinary.com/${AppConfig.cloudinaryCloudName}/image/upload/$publicId';
  }

  /// Generate thumbnail URL
  String getThumbnailUrl(String publicId, {int size = 150}) {
    return 'https://res.cloudinary.com/${AppConfig.cloudinaryCloudName}/image/upload/w_$size,h_$size,c_thumb/$publicId';
  }

  /// Get image info from Cloudinary
  Future<Map<String, dynamic>?> getImageInfo(String publicId) async {
    try {
      final url =
          'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/resources/image/upload/$publicId';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization':
              'Basic ${base64Encode(utf8.encode('${AppConfig.cloudinaryApiKey}:${AppConfig.cloudinaryApiSecret}'))}',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        print('Failed to get image info: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error getting image info: $e');
      return null;
    }
  }

  /// Check if Cloudinary is properly configured
  bool isConfigured() {
    return AppConfig.isCloudinaryConfigured;
  }

  /// Get usage statistics
  Future<Map<String, dynamic>?> getUsageStats() async {
    if (!isConfigured()) return null;

    try {
      final url =
          'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/usage';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization':
              'Basic ${base64Encode(utf8.encode('${AppConfig.cloudinaryApiKey}:${AppConfig.cloudinaryApiSecret}'))}',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        print('Failed to get usage stats: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error getting usage stats: $e');
      return null;
    }
  }
}

// Result classes for better type safety
class ImageUploadResult {
  final bool success;
  final String? url;
  final String? publicId;
  final String? error;
  final Map<String, dynamic>? metadata;

  ImageUploadResult({
    required this.success,
    this.url,
    this.publicId,
    this.error,
    this.metadata,
  });

  factory ImageUploadResult.success({
    required String url,
    required String publicId,
    Map<String, dynamic>? metadata,
  }) {
    return ImageUploadResult(
      success: true,
      url: url,
      publicId: publicId,
      metadata: metadata,
    );
  }

  factory ImageUploadResult.failure(String error) {
    return ImageUploadResult(success: false, error: error);
  }
}

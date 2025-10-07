class AppConfig {
  // Cloudinary Configuration
  // Replace these with your actual Cloudinary credentials
  static const String cloudinaryCloudName = 'dnezwebwp';
  static const String cloudinaryApiKey = '184845349787975';
  static const String cloudinaryApiSecret = 'nrTrAoeiF2LISGOfrK8Lp-KN-XM';

  // Database Configuration
  static const String databaseName = "quicksoum.db";
  static const int databaseVersion = 1;

  // App Configuration
  static const String appName = "QuickSoum";
  static const String appVersion = "1.0.0";

  // Image Configuration
  static const int maxImageSize = 1024; // pixels
  static const int imageQuality = 85; // 0-100
  static const int maxFileSize = 5 * 1024 * 1024; // 5MB in bytes

  // Supported image formats
  static const List<String> supportedImageFormats = [
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
  ];

  // Default transformations
  static const Map<String, dynamic> logoTransformation = {
    'width': 300,
    'height': 300,
    'crop': 'fill',
    'quality': 'auto',
    'format': 'png',
  };

  static const Map<String, dynamic> signatureTransformation = {
    'width': 400,
    'height': 200,
    'crop': 'fit',
    'quality': 'auto',
    'format': 'png',
    'background': 'transparent',
  };

  // Validation settings
  static const int minPasswordLength = 6;
  static const int maxPasswordLength = 50;
  static const int maxNameLength = 100;
  static const int maxEmailLength = 255;
  static const int maxAddressLength = 500;

  // Check if Cloudinary is configured
  static bool get isCloudinaryConfigured {
    return cloudinaryCloudName != 'YOUR_CLOUD_NAME' &&
        cloudinaryApiKey != 'YOUR_API_KEY' &&
        cloudinaryApiSecret != 'YOUR_API_SECRET';
  }

  // Get environment info
  static Map<String, dynamic> get environmentInfo {
    return {
      'app_name': appName,
      'app_version': appVersion,
      'database_name': databaseName,
      'database_version': databaseVersion,
      'cloudinary_configured': isCloudinaryConfigured,
      'max_image_size': maxImageSize,
      'image_quality': imageQuality,
      'max_file_size': maxFileSize,
    };
  }
}

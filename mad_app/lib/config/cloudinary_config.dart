/// Cloudinary unsigned upload configuration for mentor transcript/result proofs.
///
/// Option A: Pass at build/run time:
///   flutter run --dart-define=CLOUDINARY_CLOUD_NAME=your_cloud --dart-define=CLOUDINARY_UPLOAD_PRESET=your_preset
///
/// Option B: Paste your Cloudinary `cloud_name` and unsigned `upload_preset`
/// directly into the `defaultValue` strings below.
const String kCloudinaryCloudName = String.fromEnvironment(
  'CLOUDINARY_CLOUD_NAME',
  defaultValue: 'q7a174o0',
);

const String kCloudinaryUploadPreset = String.fromEnvironment(
  'CLOUDINARY_UPLOAD_PRESET',
  defaultValue: 'prepeer_unsigned',
);

class CloudinaryConfig {
  CloudinaryConfig._();

  static String get cloudName => kCloudinaryCloudName.trim();
  static String get uploadPreset => kCloudinaryUploadPreset.trim();

  static bool get isConfigured =>
      cloudName.isNotEmpty &&
      cloudName != 'YOUR_CLOUD_NAME' &&
      uploadPreset.isNotEmpty &&
      uploadPreset != 'YOUR_UNSIGNED_UPLOAD_PRESET';

  static Uri get imageUploadUri =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

  /// Upload endpoint for `image`, `video`, or `raw` (e.g. PDF) resources.
  static Uri uploadUriFor(String resourceType) =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload');
}

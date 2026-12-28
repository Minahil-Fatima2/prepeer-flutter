import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_service.dart';
import '../config/cloudinary_config.dart';
import '../ui/pp.dart';

export '../config/cloudinary_config.dart'
    show CloudinaryConfig, kCloudinaryCloudName, kCloudinaryUploadPreset;

class PickedProofFile {
  final String name;
  final Uint8List bytes;
  final String mimeType;
  final int sizeBytes;

  const PickedProofFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
    required this.sizeBytes,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  bool get isImage => mimeType.startsWith('image/');
}

class UploadedProofResult {
  final String url;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  const UploadedProofResult({
    required this.url,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });
}

class MentorVerificationService {
  MentorVerificationService._();
  static final MentorVerificationService instance =
      MentorVerificationService._();

  static const int maxBytes = 10 * 1024 * 1024; // 10 MB

  static String _mimeFor(String ext) {
    switch (ext.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  static String? validateCgpa(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return 'Enter your current CGPA (e.g. 3.65).';
    final parsed = double.tryParse(v);
    if (parsed == null || parsed < 0.0 || parsed > 4.0) {
      return 'CGPA must be between 0.00 and 4.00.';
    }
    return null;
  }

  static String? validateBio(String raw) {
    final v = raw.trim();
    if (v.length < 10) {
      return 'Add a short expertise & bio (at least 10 characters).';
    }
    return null;
  }

  /// Opens the native file picker for an image transcript/result proof.
  Future<PickedProofFile?> pickProofFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
    );
    if (files.isEmpty) return null;
    final file = files.first;
    final bytes = await file.xFile.readAsBytes();
    if (bytes.isEmpty) {
      throw const AuthFailure('Could not read the selected image.');
    }
    if (bytes.length > maxBytes) {
      throw const AuthFailure('Image is too large (max 10 MB).');
    }
    final ext = (file.extension ?? file.name.split('.').last).toLowerCase();
    return PickedProofFile(
      name: file.name,
      bytes: bytes,
      mimeType: _mimeFor(ext),
      sizeBytes: bytes.length,
    );
  }

  /// Uploads the transcript/result image to Cloudinary using an unsigned preset
  /// and returns its `secure_url`.
  Future<UploadedProofResult> uploadProof(PickedProofFile file,
      {String folder = 'mentor_proofs'}) async {
    if (!CloudinaryConfig.isConfigured) {
      throw const AuthFailure(
        'Cloudinary is not configured. Set CLOUDINARY_CLOUD_NAME & '
        'CLOUDINARY_UPLOAD_PRESET in lib/config/cloudinary_config.dart (or via --dart-define).',
      );
    }

    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
    final req = http.MultipartRequest('POST', CloudinaryConfig.imageUploadUri)
      ..fields['upload_preset'] = CloudinaryConfig.uploadPreset
      ..fields['folder'] = 'prepeer/$folder/$uid'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          file.bytes,
          filename: file.name,
        ),
      );

    try {
      final streamed = await req.send().timeout(const Duration(seconds: 25));
      final body = await streamed.stream.bytesToString();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        final errMsg =
            (decoded['error'] as Map<String, dynamic>?)?['message'] as String?;
        throw AuthFailure(
            errMsg ?? 'Cloudinary upload failed (${streamed.statusCode}).');
      }
      final secureUrl = decoded['secure_url'] as String?;
      if (secureUrl == null || secureUrl.isEmpty) {
        throw const AuthFailure('Cloudinary did not return a secure_url.');
      }
      return UploadedProofResult(
        url: secureUrl,
        fileName: file.name,
        mimeType: file.mimeType,
        sizeBytes: file.sizeBytes,
      );
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure('Upload failed: $e');
    }
  }
}

/// Shared transcript/result proof upload card used in mentor signup and onboarding.
class TranscriptProofCard extends StatelessWidget {
  final PickedProofFile? file;
  final bool uploading;
  final VoidCallback onPick;

  const TranscriptProofCard({
    super.key,
    required this.file,
    required this.onPick,
    this.uploading = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = file != null;
    return PpCard(
      bottom: 16,
      padding: const EdgeInsets.all(16),
      onTap: uploading ? null : onPick,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: hasFile ? const Color(0xFFE8F5E9) : const Color(0xFFE8ECF8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              hasFile ? Icons.image_outlined : Icons.add_photo_alternate_outlined,
              color: hasFile ? Pp.green : Pp.blue,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Transcript / Result proof',
                    style: Pp.t(15, w: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(
                  hasFile
                      ? '${file!.name} · ${file!.formattedSize}'
                      : 'Upload JPG or PNG photo of your grade sheet',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Pp.t(12.5, c: hasFile ? Pp.green : Pp.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: hasFile ? const Color(0xFFE8F5E9) : const Color(0xFFE8ECF8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              uploading
                  ? 'Uploading...'
                  : (hasFile ? 'Change' : 'Choose image'),
              style: Pp.t(
                13,
                w: FontWeight.w600,
                c: hasFile ? Pp.green : Pp.blue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

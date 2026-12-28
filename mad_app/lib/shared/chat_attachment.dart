import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../config/cloudinary_config.dart';
import '../ui/pp.dart';

/// Uploaded attachment metadata stored on a chat message.
class ChatAttachment {
  final String url;
  final String type; // 'image', 'video', or 'pdf'
  final String name;
  final int sizeBytes;

  const ChatAttachment({
    required this.url,
    required this.type,
    required this.name,
    required this.sizeBytes,
  });

  String get previewLabel => switch (type) {
        'image' => 'Photo',
        'video' => 'Video',
        'pdf' => name.isNotEmpty ? name : 'PDF document',
        _ => name.isNotEmpty ? name : 'Attachment',
      };
}

/// Picks, validates, uploads, and renders PDF, image, and video chat attachments.
class ChatAttachmentService {
  ChatAttachmentService._();
  static final ChatAttachmentService instance = ChatAttachmentService._();

  static const int maxBytes = 25 * 1024 * 1024; // 25 MB
  static const imageExts = {'png', 'jpg', 'jpeg', 'webp', 'gif', 'heic'};
  static const videoExts = {'mp4', 'mov', 'mkv', 'webm', 'avi', '3gp'};
  static const pdfExts = {'pdf'};

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Shows a sheet to choose Image, Video, or PDF, then uploads to Cloudinary.
  /// Returns `null` if the user cancels.
  Future<ChatAttachment?> pickAndUpload(BuildContext context) async {
    final choice = await showPpSheet<String>(context, (ctx) {
      Widget option({
        required IconData icon,
        required String title,
        required String subtitle,
        required String value,
      }) =>
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.pop(ctx, value),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Pp.line)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF3FA),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 22, color: Pp.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: Pp.t(15.5, w: FontWeight.w600)),
                        Text(subtitle, style: Pp.t(12.5, c: Pp.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Share attachment'),
          option(
            icon: Icons.image_outlined,
            title: 'Image',
            subtitle: 'PNG, JPG, WEBP, GIF',
            value: 'image',
          ),
          option(
            icon: Icons.videocam_outlined,
            title: 'Video',
            subtitle: 'MP4, MOV, MKV, WEBM',
            value: 'video',
          ),
          option(
            icon: Icons.picture_as_pdf_outlined,
            title: 'PDF document',
            subtitle: 'Notes, slides, or handouts (.pdf)',
            value: 'pdf',
          ),
          const SizedBox(height: 14),
          fullW(OutBtn('Cancel', height: 50, onTap: () => Navigator.pop(ctx))),
        ],
      );
    });

    if (choice == null) return null;

    final List<PlatformFile> files;
    if (choice == 'image') {
      files = await FilePicker.pickFiles(type: FileType.image);
    } else if (choice == 'video') {
      files = await FilePicker.pickFiles(type: FileType.video);
    } else {
      files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
    }

    if (files.isEmpty) return null;
    final file = files.first;
    final ext = (file.extension ?? file.name.split('.').last).toLowerCase();

    final String resolvedType;
    final String resourceType;
    if (choice == 'image' && imageExts.contains(ext)) {
      resolvedType = 'image';
      resourceType = 'image';
    } else if (choice == 'video' && videoExts.contains(ext)) {
      resolvedType = 'video';
      resourceType = 'video';
    } else if (choice == 'pdf' && pdfExts.contains(ext)) {
      resolvedType = 'pdf';
      resourceType = 'raw';
    } else {
      throw Exception('Only PDF, image, and video files are supported.');
    }

    final bytes = await file.xFile.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('Could not read the selected file.');
    }
    if (bytes.length > maxBytes) {
      throw Exception('File is too large (max 25 MB).');
    }

    if (!CloudinaryConfig.isConfigured) {
      throw Exception('File upload is not configured.');
    }

    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
    final req = http.MultipartRequest(
      'POST',
      CloudinaryConfig.uploadUriFor(resourceType),
    )
      ..fields['upload_preset'] = CloudinaryConfig.uploadPreset
      ..fields['folder'] = 'prepeer/chat_attachments/$uid'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: file.name,
        ),
      );

    final streamed = await req.send().timeout(const Duration(seconds: 60));
    final body = await streamed.stream.bytesToString();
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      final errMsg =
          (decoded['error'] as Map<String, dynamic>?)?['message'] as String?;
      throw Exception(errMsg ?? 'Upload failed (${streamed.statusCode}).');
    }
    final secureUrl = decoded['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Upload did not return a file URL.');
    }

    return ChatAttachment(
      url: secureUrl,
      type: resolvedType,
      name: file.name,
      sizeBytes: bytes.length,
    );
  }

  /// Opens a PDF or video URL in an external viewer/player.
  static Future<void> openExternal(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      ppSnack(context, 'Invalid file link.');
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ppSnack(context, 'Could not open this file.');
    }
  }
}

/// Renders an image, video, or PDF attachment inside a chat bubble.
class ChatAttachmentContent extends StatelessWidget {
  final String url;
  final String type; // 'image', 'video', 'pdf'
  final String name;
  final int sizeBytes;
  final bool mine;

  const ChatAttachmentContent({
    super.key,
    required this.url,
    required this.type,
    required this.name,
    required this.sizeBytes,
    required this.mine,
  });

  @override
  Widget build(BuildContext context) {
    final fg = mine ? Colors.white : Pp.ink;
    final sub = mine ? Colors.white70 : Pp.muted;
    final sizeLabel = ChatAttachmentService.formatBytes(sizeBytes);

    if (type == 'image') {
      return GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _FullScreenImageScreen(url: url, title: name),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220, minWidth: 160),
            child: Image.network(
              url,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) {
                if (progress == null) return child;
                return SizedBox(
                  height: 140,
                  width: 180,
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fg,
                    ),
                  ),
                );
              },
              errorBuilder: (_, _, _) => Container(
                padding: const EdgeInsets.all(12),
                color: mine ? Colors.white12 : Pp.bg,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.broken_image_outlined, size: 20, color: fg),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        name.isEmpty ? 'Image' : name,
                        style: Pp.t(13, c: fg),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final isVideo = type == 'video';
    return GestureDetector(
      onTap: () => ChatAttachmentService.openExternal(context, url),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: mine ? Colors.white24 : const Color(0xFFEFF3FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isVideo ? Icons.play_arrow_rounded : Icons.picture_as_pdf_rounded,
              size: 22,
              color: mine ? Colors.white : Pp.blue,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isNotEmpty
                      ? name
                      : (isVideo ? 'Video attachment' : 'PDF document'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Pp.t(14, w: FontWeight.w600, c: fg, h: 1.25),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    isVideo ? 'Tap to play video' : 'Tap to open PDF',
                    if (sizeLabel.isNotEmpty) sizeLabel,
                  ].join(' · '),
                  style: Pp.t(12, c: sub),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenImageScreen extends StatelessWidget {
  final String url;
  final String title;
  const _FullScreenImageScreen({required this.url, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          title.isNotEmpty ? title : 'Image',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          child: Image.network(url, fit: BoxFit.contain),
        ),
      ),
    );
  }
}


/// Files attached to session notes are stored as JSON strings on the booking.
String encodeNoteFile(ChatAttachment a) =>
    jsonEncode({'url': a.url, 'type': a.type, 'name': a.name, 'size': a.sizeBytes});

ChatAttachment? decodeNoteFile(String s) {
  try {
    final m = jsonDecode(s) as Map<String, dynamic>;
    final url = m['url'] as String?;
    if (url == null || url.isEmpty) return null;
    return ChatAttachment(
      url: url,
      type: (m['type'] as String?) ?? 'pdf',
      name: (m['name'] as String?) ?? '',
      sizeBytes: (m['size'] as num?)?.toInt() ?? 0,
    );
  } catch (_) {
    return null;
  }
}

/// Cards for the files attached to session notes. Pass [onRemove] on the
/// mentor side to show a remove button.
class NoteFileList extends StatelessWidget {
  final List<String> files;
  final void Function(int index)? onRemove;
  const NoteFileList({super.key, required this.files, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < files.length; i++)
          if (decodeNoteFile(files[i]) case final a?)
            PpCard(
              child: Row(
                children: [
                  Expanded(
                    child: ChatAttachmentContent(
                      url: a.url,
                      type: a.type,
                      name: a.name,
                      sizeBytes: a.sizeBytes,
                      mine: false,
                    ),
                  ),
                  if (onRemove != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onRemove!(i),
                      child: const Padding(
                        padding: EdgeInsets.only(left: 10),
                        child: Icon(Icons.close_rounded, size: 20, color: Pp.muted),
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

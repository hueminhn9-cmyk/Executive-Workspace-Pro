import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Kết quả upload file
class UploadResult {
  final bool success;
  final String? downloadUrl;
  final String? fileName;
  final String? errorMessage;

  const UploadResult({
    required this.success,
    this.downloadUrl,
    this.fileName,
    this.errorMessage,
  });
}

/// Service xử lý upload file lên Firebase Storage
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Cho phép người dùng chọn file (PDF, Docx, Ảnh...) và upload lên Storage.
  /// [onProgress] callback trả về tiến trình 0.0 → 1.0
  Future<UploadResult> pickAndUploadFile({
    required String workspaceId,
    required String taskId,
    void Function(double progress)? onProgress,
  }) async {
    try {
      // Mở file picker
      final result = await FilePicker.pickFiles(
        allowMultiple: false,
        type: FileType.custom,
        allowedExtensions: [
          'jpg', 'jpeg', 'png', 'gif', 'webp',
          'pdf', 'doc', 'docx', 'xls', 'xlsx',
          'ppt', 'pptx', 'txt', 'zip',
        ],
      );

      if (result == null || result.files.isEmpty) {
        return const UploadResult(success: false, errorMessage: 'Không có file nào được chọn.');
      }

      final pickedFile = result.files.first;
      final String fileName = pickedFile.name;
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String storagePath = 'workspaces/$workspaceId/tasks/$taskId/$timestamp\_$fileName';

      late UploadTask uploadTask;

      if (kIsWeb) {
        // Web: dùng bytes
        if (pickedFile.bytes == null) {
          return const UploadResult(success: false, errorMessage: 'Không đọc được file.');
        }
        final ref = _storage.ref().child(storagePath);
        uploadTask = ref.putData(
          pickedFile.bytes!,
          SettableMetadata(contentType: _getMimeType(fileName)),
        );
      } else {
        // Mobile/Desktop: dùng file path
        if (pickedFile.path == null) {
          return const UploadResult(success: false, errorMessage: 'Đường dẫn file không hợp lệ.');
        }
        final file = File(pickedFile.path!);
        final ref = _storage.ref().child(storagePath);
        uploadTask = ref.putFile(
          file,
          SettableMetadata(contentType: _getMimeType(fileName)),
        );
      }

      // Lắng nghe tiến trình upload
      uploadTask.snapshotEvents.listen((snapshot) {
        if (snapshot.totalBytes > 0) {
          final progress = snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress?.call(progress);
        }
      });

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return UploadResult(
        success: true,
        downloadUrl: downloadUrl,
        fileName: fileName,
      );
    } on FirebaseException catch (e) {
      return UploadResult(
        success: false,
        errorMessage: 'Firebase lỗi: ${e.message}',
      );
    } catch (e) {
      return UploadResult(
        success: false,
        errorMessage: 'Lỗi không xác định: $e',
      );
    }
  }

  /// Xóa file trên Firebase Storage theo URL
  Future<void> deleteFileByUrl(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      await ref.delete();
    } catch (e) {
      debugPrint('StorageService.deleteFileByUrl error: $e');
    }
  }

  /// Trả về MIME type dựa vào extension
  String _getMimeType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg': return 'image/jpeg';
      case 'png': return 'image/png';
      case 'gif': return 'image/gif';
      case 'webp': return 'image/webp';
      case 'pdf': return 'application/pdf';
      case 'doc': return 'application/msword';
      case 'docx': return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xls': return 'application/vnd.ms-excel';
      case 'xlsx': return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'ppt': return 'application/vnd.ms-powerpoint';
      case 'pptx': return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'txt': return 'text/plain';
      case 'zip': return 'application/zip';
      default: return 'application/octet-stream';
    }
  }

  /// Kiểm tra URL có phải ảnh không
  static bool isImageUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.jpg') ||
        lower.contains('.jpeg') ||
        lower.contains('.png') ||
        lower.contains('.gif') ||
        lower.contains('.webp');
  }

  /// Lấy icon theo loại file
  static String getFileIcon(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf': return '📄';
      case 'doc':
      case 'docx': return '📝';
      case 'xls':
      case 'xlsx': return '📊';
      case 'ppt':
      case 'pptx': return '📑';
      case 'zip': return '🗜️';
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp': return '🖼️';
      default: return '📎';
    }
  }
}

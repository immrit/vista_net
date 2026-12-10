import 'dart:io';
import 'dart:typed_data';
import 'package:mime/mime.dart';
import '../config/app_config.dart';
import '../utils/persian_utils.dart';
import 'api_client.dart';

class ArvanUploadService {
  static Future<String> uploadImage(
    File imageFile,
    String folder, {
    String? customFileName,
  }) async {
    return uploadFile(imageFile, folder, customFileName: customFileName);
  }

  static Future<String> uploadFile(
    File file,
    String folder, {
    String? customFileName,
  }) async {
    final bytes = await file.readAsBytes();
    final name = customFileName ?? file.uri.pathSegments.last;
    final contentType = lookupMimeType(name) ?? 'application/octet-stream';
    return uploadFileFromBytes(bytes, name, folder, contentType);
  }

  static Future<String> uploadFileFromBytes(
    Uint8List bytes,
    String fileName,
    String folder,
    String contentType,
  ) async {
    return ApiClient().presignAndUpload(
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
      folder: folder,
    );
  }

  static Future<void> deleteFile(String fileUrl) async {
    final key = PersianUtils.normalizeS3ObjectKey(fileUrl);
    if (key.isEmpty) return;
    await ApiClient().deleteStorageObject(key);
  }

  static bool isValidImageFile(String filePath) {
    final extension = filePath.split('.').last.toLowerCase();
    return AppConfig.allowedImageTypes.contains(extension);
  }

  static bool isValidDocumentFile(String filePath) {
    final extension = filePath.split('.').last.toLowerCase();
    return AppConfig.allowedDocumentTypes.contains(extension);
  }

  static bool isValidFileSize(int fileSizeInBytes) {
    final maxSizeInBytes = AppConfig.maxFileSizeMB * 1024 * 1024;
    return fileSizeInBytes <= maxSizeInBytes;
  }
}

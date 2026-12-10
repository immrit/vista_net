import 'dart:io';
import 'package:mime/mime.dart';
import '../../../../models/user_document_model.dart';
import '../../../../services/api_client.dart';
import '../../../../utils/persian_utils.dart';

class DocumentRepository {
  final ApiClient _api = ApiClient();

  Future<List<UserDocument>> getUserDocuments() async {
    try {
      final res = await _api.get('documents');
      final list = (res['documents'] as List?) ?? [];
      return list
          .map((json) => UserDocument.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('خطا در بارگذاری مدارک: $e');
    }
  }

  Future<UserDocument> uploadDocument({
    required File file,
    required String title,
    required String fileType,
  }) async {
    try {
      final bytes = await file.readAsBytes();
      final ext = file.path.contains('.')
          ? file.path.split('.').last.toLowerCase()
          : 'bin';
      final safeBase = title
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
          .replaceAll(RegExp(r'_+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
      final prefix = safeBase.isEmpty ? 'doc' : safeBase;
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_$prefix.$ext';
      final contentType =
          lookupMimeType(file.path) ?? 'application/octet-stream';
      final userId = _api.currentUserId ?? 'unknown';

      final publicUrl = await _api.presignAndUpload(
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
        folder: 'user_docs/$userId',
      );

      final res = await _api.post(
        'documents',
        body: {
          'title': title,
          'file_url': publicUrl,
          'file_type': fileType,
          'size_bytes': bytes.length,
        },
      );
      return UserDocument.fromJson(res['document'] as Map<String, dynamic>);
    } catch (e) {
      throw Exception('خطا در آپلود مدرک: $e');
    }
  }

  Future<void> deleteDocument(String documentId, String fileUrl) async {
    try {
      await _api.delete('documents/$documentId');
      final key = PersianUtils.normalizeS3ObjectKey(fileUrl);
      if (key.isNotEmpty) {
        await _api.deleteStorageObject(key);
      }
    } catch (e) {
      throw Exception('خطا در حذف مدرک: $e');
    }
  }
}

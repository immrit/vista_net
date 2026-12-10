import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mime/mime.dart';
import '../../../../models/service_model.dart';
import '../../../../models/ticket_model.dart';
import '../../../../services/api_client.dart';
import '../../../../services/service_api.dart';

class TicketRepository {
  final ApiClient _api = ApiClient();
  final ServiceApi _serviceApi = ServiceApi();

  Future<Service> getServiceWithFields(String serviceId) {
    return _serviceApi.getServiceWithFields(serviceId);
  }

  Future<String> uploadFile(File file) async {
    final bytes = await file.readAsBytes();
    final name = file.uri.pathSegments.last;
    final contentType = lookupMimeType(name) ?? 'application/octet-stream';
    return _api.presignAndUpload(
      bytes: bytes,
      fileName: name,
      contentType: contentType,
      folder: 'ticket_attachments',
    );
  }

  Future<String> submitTicket({
    required String userId,
    required String serviceId,
    required String title,
    required String description,
    required Map<String, dynamic> dynamicFields,
    List<String>? fileUrls,
  }) async {
    final res = await _api.post(
      'tickets',
      body: {
        'service_id': serviceId,
        'title': title,
        'description': description,
        'dynamic_fields': dynamicFields,
        'uploaded_files': (fileUrls ?? [])
            .map((url) => {'name': url.split('/').last, 'url': url})
            .toList(),
      },
    );
    final ticket = res['ticket'] as Map<String, dynamic>;
    return ticket['id'].toString();
  }

  Future<List<TicketModel>> getUserTickets(String userId) async {
    final res = await _api.get('tickets');
    final list = (res['tickets'] as List?) ?? [];
    return list
        .map((json) => TicketModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}

final ticketRepositoryProvider = Provider<TicketRepository>((ref) {
  return TicketRepository();
});

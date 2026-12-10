import 'dart:typed_data';
import '../models/ticket_model.dart';
import 'api_client.dart';

class TicketService {
  final ApiClient _api = ApiClient();

  Future<TicketModel> createTicket({
    required String serviceId,
    required String serviceTitle,
    required String title,
    required String description,
    String? nationalId,
    String? personalCode,
    String? address,
    DateTime? birthDate,
    Map<String, dynamic>? dynamicFields,
    Map<String, dynamic>? details,
    List<Map<String, dynamic>>? uploadedFiles,
    bool payWithWallet = false,
    String? paymentId,
  }) async {
    try {
      final res = await _api.post(
        'tickets',
        body: {
          'service_id': serviceId,
          'title': title,
          'description': description,
          if (nationalId != null) 'national_id': nationalId,
          if (personalCode != null) 'personal_code': personalCode,
          if (address != null) 'address': address,
          if (birthDate != null)
            'birth_date': birthDate.toIso8601String().split('T').first,
          'dynamic_fields': dynamicFields ?? {},
          'details': details ?? {},
          'uploaded_files': uploadedFiles ?? [],
          'pay_with_wallet': payWithWallet,
          if (paymentId != null) 'payment_id': paymentId,
        },
      );
      return TicketModel.fromJson(res['ticket'] as Map<String, dynamic>);
    } catch (e) {
      throw Exception('خطا در ایجاد تیکت: $e');
    }
  }

  Future<List<TicketModel>> getUserTickets() async {
    try {
      final res = await _api.get('tickets');
      final list = (res['tickets'] as List?) ?? [];
      return list
          .map((json) => TicketModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('خطا در دریافت تیکت‌ها: $e');
    }
  }

  Future<TicketModel> getTicketById(String ticketId) async {
    try {
      final res = await _api.get('tickets/$ticketId');
      return TicketModel.fromJson(res['ticket'] as Map<String, dynamic>);
    } catch (e) {
      throw Exception('خطا در دریافت تیکت: $e');
    }
  }

  Future<void> updateTicketStatus(String ticketId, String status) async {
    await _api.patch('admin/tickets/$ticketId', body: {'status': status});
  }

  Future<void> cancelTicket(String ticketId) async {
    await _api.post('tickets/$ticketId/cancel');
  }

  Future<String> uploadFile(
    String ticketId,
    String fieldName,
    String fileName,
    List<int> fileBytes,
    String fileType,
  ) async {
    return _api.presignAndUpload(
      bytes: Uint8List.fromList(fileBytes),
      fileName: fileName,
      contentType: fileType,
      folder: 'tickets/$ticketId/$fieldName',
    );
  }
}

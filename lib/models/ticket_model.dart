enum TicketStatus {
  pending, // در انتظار بررسی
  processing, // در حال پردازش
  completed, // تکمیل شده
  cancelled, // لغو شده
  rejected, // رد شده
}

class TicketModel {
  final String id;
  final String? trackingCode;
  final String userId;
  final String serviceId;
  final String serviceTitle;
  final String? serviceCategory;
  final String title;
  final String description;

  // فیلدهای خاص درخواست
  final String? nationalId;
  final String? personalCode;
  final String? address;
  final DateTime? birthDate;

  // فایل‌های آپلود شده
  final List<Map<String, dynamic>> uploadedFiles;

  // فیلدهای پویا
  final Map<String, dynamic> dynamicFields;

  // جزئیات درخواست
  final Map<String, dynamic> details;
  final TicketStatus status;
  final String rawStatus;
  final String? statusDetail;
  final String? paymentStatus;
  final double? paymentAmount;

  // پاسخ و پیگیری
  final String? response;
  final String? adminNotes;
  final String? assignedTo;
  final List<dynamic> attachments;

  // زمان‌بندی
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  final DateTime? dueDate;

  TicketModel({
    required this.id,
    this.trackingCode,
    required this.userId,
    required this.serviceId,
    required this.serviceTitle,
    this.serviceCategory,
    required this.title,
    required this.description,
    this.nationalId,
    this.personalCode,
    this.address,
    this.birthDate,
    required this.uploadedFiles,
    required this.dynamicFields,
    required this.details,
    required this.status,
    this.rawStatus = 'open',
    this.statusDetail,
    this.paymentStatus,
    this.paymentAmount,
    this.response,
    this.adminNotes,
    this.assignedTo,
    this.attachments = const [],
    required this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.dueDate,
  });

  String get displayCode =>
      (trackingCode != null && trackingCode!.isNotEmpty)
          ? trackingCode!
          : id.substring(0, id.length < 8 ? id.length : 8);

  bool get canCancel {
    final s = rawStatus.toLowerCase();
    return s == 'open' ||
        s == 'submitted' ||
        s == 'pending' ||
        s == 'pending_payment';
  }

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? 'open').toString();
    return TicketModel(
      id: (json['id'] ?? '').toString(),
      trackingCode: json['tracking_code']?.toString(),
      userId: (json['user_id'] ?? '').toString(),
      serviceId: (json['service_id'] ?? '').toString(),
      serviceTitle: (json['service_title'] ?? '').toString(),
      serviceCategory: json['service_category']?.toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      nationalId: json['national_id']?.toString(),
      personalCode: json['personal_code']?.toString(),
      address: json['address']?.toString(),
      birthDate: json['birth_date'] != null
          ? DateTime.tryParse(json['birth_date'].toString())
          : null,
      uploadedFiles: List<Map<String, dynamic>>.from(
        ((json['uploaded_files'] as List?) ?? const []).whereType<Map>().map(
              (m) => Map<String, dynamic>.from(m),
            ),
      ),
      dynamicFields: json['dynamic_fields'] is Map
          ? Map<String, dynamic>.from(json['dynamic_fields'] as Map)
          : {},
      details: json['details'] is Map
          ? Map<String, dynamic>.from(json['details'] as Map)
          : {},
      status: _statusFromString(rawStatus),
      rawStatus: rawStatus,
      statusDetail: json['status_detail']?.toString(),
      paymentStatus: json['payment_status']?.toString(),
      paymentAmount: (json['payment_amount'] as num?)?.toDouble(),
      response: json['response']?.toString(),
      adminNotes: json['admin_notes']?.toString(),
      assignedTo: json['assigned_to']?.toString(),
      attachments: List<dynamic>.from(json['attachments'] ?? const []),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'].toString())
          : null,
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tracking_code': trackingCode,
      'user_id': userId,
      'service_id': serviceId,
      'service_title': serviceTitle,
      'service_category': serviceCategory,
      'title': title,
      'description': description,
      'national_id': nationalId,
      'personal_code': personalCode,
      'address': address,
      'birth_date': birthDate?.toIso8601String(),
      'uploaded_files': uploadedFiles,
      'dynamic_fields': dynamicFields,
      'details': details,
      'status': rawStatus,
      'status_detail': statusDetail,
      'payment_status': paymentStatus,
      'payment_amount': paymentAmount,
      'response': response,
      'admin_notes': adminNotes,
      'assigned_to': assignedTo,
      'attachments': attachments,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
    };
  }

  static TicketStatus _statusFromString(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'pending':
      case 'open':
      case 'submitted':
      case 'pending_payment':
        return TicketStatus.pending;
      case 'processing':
      case 'in_progress':
        return TicketStatus.processing;
      case 'completed':
      case 'answered':
      case 'done':
      case 'closed':
        return TicketStatus.completed;
      case 'cancelled':
        return TicketStatus.cancelled;
      case 'rejected':
        return TicketStatus.rejected;
      default:
        return TicketStatus.pending;
    }
  }

  String getStatusText() {
    switch (rawStatus.toLowerCase()) {
      case 'open':
      case 'submitted':
      case 'pending':
        return 'در انتظار بررسی';
      case 'pending_payment':
        return 'در انتظار پرداخت';
      case 'processing':
      case 'in_progress':
        return 'در حال انجام';
      case 'answered':
        return 'پاسخ داده شده';
      case 'completed':
      case 'done':
        return 'تکمیل شده';
      case 'closed':
        return 'بسته شده';
      case 'cancelled':
        return 'لغو شده';
      case 'rejected':
        return 'رد شده';
      default:
        switch (status) {
          case TicketStatus.pending:
            return 'در انتظار بررسی';
          case TicketStatus.processing:
            return 'در حال پردازش';
          case TicketStatus.completed:
            return 'تکمیل شده';
          case TicketStatus.cancelled:
            return 'لغو شده';
          case TicketStatus.rejected:
            return 'رد شده';
        }
    }
  }
}

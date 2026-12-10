import 'service_field_model.dart';

class Service {
  final String id;
  final String? categoryId;
  final String? categoryTitle;
  final String title;
  final String description;
  final String icon;
  final String? imageUrl;
  final String? bazaarSku;
  final bool isActive;
  final bool isPopular;

  // تنظیمات خاص هر خدمت
  final bool requiresDocuments;
  final bool requiresFiles;
  final bool requiresNationalId;
  final bool requiresPersonalCode;
  final bool requiresPhoneVerification;
  final bool requiresAddress;
  final bool requiresBirthDate;

  // تنظیمات فایل
  final int maxFileSizeMb;
  final List<String> allowedFileTypes;
  final int maxFilesCount;

  // تنظیمات زمان و هزینه
  final int processingTimeDays;
  final double costAmount;
  final double basePrice;
  final bool isPaidService;

  // فیلدهای پویا
  final List<dynamic> customFields;
  final List<dynamic> dynamicFields;
  final Map<String, dynamic> validationRules;
  final Map<String, dynamic> formConfig;

  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  // فیلدهای پویا از جدول جداگانه
  final List<ServiceField> fields;

  Service({
    required this.id,
    this.categoryId,
    this.categoryTitle,
    required this.title,
    required this.description,
    required this.icon,
    this.imageUrl,
    this.bazaarSku,
    required this.isActive,
    this.isPopular = false,
    required this.requiresDocuments,
    this.requiresFiles = false,
    required this.requiresNationalId,
    required this.requiresPersonalCode,
    required this.requiresPhoneVerification,
    required this.requiresAddress,
    required this.requiresBirthDate,
    required this.maxFileSizeMb,
    required this.allowedFileTypes,
    required this.maxFilesCount,
    required this.processingTimeDays,
    required this.costAmount,
    this.basePrice = 0,
    required this.isPaidService,
    required this.customFields,
    this.dynamicFields = const [],
    required this.validationRules,
    required this.formConfig,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.fields = const [],
  });

  double get effectiveCost => costAmount > 0 ? costAmount : basePrice;

  factory Service.fromJson(Map<String, dynamic> json) {
    final parsedCost = ((json['cost_amount'] ?? json['base_price']) ?? 0)
        .toDouble();
    final parsedBasePrice = ((json['base_price'] ?? json['cost_amount']) ?? 0)
        .toDouble();
    final rawFields = (json['fields'] as List?) ?? const [];
    final parsedFields = rawFields
        .whereType<Map<String, dynamic>>()
        .map(ServiceField.fromJson)
        .toList();

    return Service(
      id: (json['id'] ?? '').toString(),
      categoryId: json['category_id']?.toString(),
      categoryTitle: json['category_title']?.toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      icon: (json['icon'] ?? 'description').toString(),
      imageUrl: json['image_url']?.toString(),
      bazaarSku: json['bazaar_sku']?.toString(),
      isActive: json['is_active'] ?? true,
      isPopular: json['is_popular'] ?? false,
      requiresDocuments: json['requires_documents'] ?? false,
      requiresFiles: json['requires_files'] ?? false,
      requiresNationalId: json['requires_national_id'] ?? false,
      requiresPersonalCode: json['requires_personal_code'] ?? false,
      requiresPhoneVerification: json['requires_phone_verification'] ?? false,
      requiresAddress: json['requires_address'] ?? false,
      requiresBirthDate: json['requires_birth_date'] ?? false,
      maxFileSizeMb: (json['max_file_size_mb'] as num?)?.toInt() ?? 10,
      allowedFileTypes: List<String>.from(
        json['allowed_file_types'] ?? const ['pdf', 'jpg', 'png'],
      ),
      maxFilesCount: (json['max_files_count'] as num?)?.toInt() ?? 5,
      processingTimeDays: (json['processing_time_days'] as num?)?.toInt() ?? 3,
      costAmount: parsedCost,
      basePrice: parsedBasePrice,
      isPaidService: json['is_paid_service'] ?? (parsedCost > 0),
      customFields: List<dynamic>.from(json['custom_fields'] ?? const []),
      dynamicFields: List<dynamic>.from(json['dynamic_fields'] ?? const []),
      validationRules: json['validation_rules'] is Map
          ? Map<String, dynamic>.from(json['validation_rules'] as Map)
          : {},
      formConfig: json['form_config'] is Map
          ? Map<String, dynamic>.from(json['form_config'] as Map)
          : {},
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse((json['updated_at'] ?? '').toString()) ??
          DateTime.now(),
      fields: parsedFields,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category_id': categoryId,
      'category_title': categoryTitle,
      'title': title,
      'description': description,
      'icon': icon,
      'image_url': imageUrl,
      'bazaar_sku': bazaarSku,
      'is_active': isActive,
      'is_popular': isPopular,
      'requires_documents': requiresDocuments,
      'requires_files': requiresFiles,
      'requires_national_id': requiresNationalId,
      'requires_personal_code': requiresPersonalCode,
      'requires_phone_verification': requiresPhoneVerification,
      'requires_address': requiresAddress,
      'requires_birth_date': requiresBirthDate,
      'max_file_size_mb': maxFileSizeMb,
      'allowed_file_types': allowedFileTypes,
      'max_files_count': maxFilesCount,
      'processing_time_days': processingTimeDays,
      'cost_amount': costAmount,
      'base_price': basePrice,
      'is_paid_service': isPaidService,
      'custom_fields': customFields,
      'dynamic_fields': dynamicFields,
      'validation_rules': validationRules,
      'form_config': formConfig,
      'sort_order': sortOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Service copyWith({
    String? id,
    String? categoryId,
    String? categoryTitle,
    String? title,
    String? description,
    String? icon,
    String? imageUrl,
    String? bazaarSku,
    bool? isActive,
    bool? isPopular,
    bool? requiresDocuments,
    bool? requiresFiles,
    bool? requiresNationalId,
    bool? requiresPersonalCode,
    bool? requiresPhoneVerification,
    bool? requiresAddress,
    bool? requiresBirthDate,
    int? maxFileSizeMb,
    List<String>? allowedFileTypes,
    int? maxFilesCount,
    int? processingTimeDays,
    double? costAmount,
    double? basePrice,
    bool? isPaidService,
    List<dynamic>? customFields,
    List<dynamic>? dynamicFields,
    Map<String, dynamic>? validationRules,
    Map<String, dynamic>? formConfig,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<ServiceField>? fields,
  }) {
    return Service(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      categoryTitle: categoryTitle ?? this.categoryTitle,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      imageUrl: imageUrl ?? this.imageUrl,
      bazaarSku: bazaarSku ?? this.bazaarSku,
      isActive: isActive ?? this.isActive,
      isPopular: isPopular ?? this.isPopular,
      requiresDocuments: requiresDocuments ?? this.requiresDocuments,
      requiresFiles: requiresFiles ?? this.requiresFiles,
      requiresNationalId: requiresNationalId ?? this.requiresNationalId,
      requiresPersonalCode: requiresPersonalCode ?? this.requiresPersonalCode,
      requiresPhoneVerification:
          requiresPhoneVerification ?? this.requiresPhoneVerification,
      requiresAddress: requiresAddress ?? this.requiresAddress,
      requiresBirthDate: requiresBirthDate ?? this.requiresBirthDate,
      maxFileSizeMb: maxFileSizeMb ?? this.maxFileSizeMb,
      allowedFileTypes: allowedFileTypes ?? this.allowedFileTypes,
      maxFilesCount: maxFilesCount ?? this.maxFilesCount,
      processingTimeDays: processingTimeDays ?? this.processingTimeDays,
      costAmount: costAmount ?? this.costAmount,
      basePrice: basePrice ?? this.basePrice,
      isPaidService: isPaidService ?? this.isPaidService,
      customFields: customFields ?? this.customFields,
      dynamicFields: dynamicFields ?? this.dynamicFields,
      validationRules: validationRules ?? this.validationRules,
      formConfig: formConfig ?? this.formConfig,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      fields: fields ?? this.fields,
    );
  }
}

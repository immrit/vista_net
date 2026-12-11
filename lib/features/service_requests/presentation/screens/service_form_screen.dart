import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../../../models/service_model.dart';
import '../../../../models/service_field_model.dart';
import '../../../../services/service_api.dart';
import '../../../../services/ticket_service.dart';
import '../../../../services/arvan_upload_service.dart';
import '../../../../services/service_payment_service.dart';
import '../../../../config/app_theme.dart';
import '../../../../utils/persian_utils.dart';
import '../../../documents/presentation/providers/documents_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../wallet/presentation/providers/wallet_provider.dart';
import '../providers/my_tickets_provider.dart';

import '../../../../widgets/service_icon.dart';
import '../../../../widgets/shimmer_loading.dart';
import '../../../../widgets/vista_ui.dart';

class ServiceFormScreen extends ConsumerStatefulWidget {
  final Service service;

  const ServiceFormScreen({super.key, required this.service});

  @override
  ConsumerState<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

class _ServiceFormScreenState extends ConsumerState<ServiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ServiceApi _serviceApi = ServiceApi();
  final TicketService _ticketService = TicketService();

  // State
  int _currentStep = 0;
  bool _isLoading = true;
  bool _isSubmitting = false;

  // Data
  final Map<String, dynamic> _formData = {};
  final Map<String, File> _selectedFiles = {};
  final Map<String, String> _uploadedFileUrls = {};
  List<ServiceField> _serviceFields = [];

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    if (widget.service.requiresNationalId && auth.nationalId != null) {
      _formData['national_id'] = auth.nationalId;
    }
    if (widget.service.requiresBirthDate && auth.birthDate != null) {
      _formData['birth_date'] = auth.birthDate;
    }
    _loadServiceDetails();
  }

  Future<void> _loadServiceDetails() async {
    try {
      setState(() => _isLoading = true);
      final serviceWithFields = await _serviceApi.getServiceWithFields(
        widget.service.id,
      );
      setState(() {
        _serviceFields = serviceWithFields.fields;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _serviceFields = widget.service.fields;
          _isLoading = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطا در بارگذاری جزئیات فرم: $e')));
      }
    }
  }

  List<ServiceField> get _effectiveFileFields {
    final fileFields = _serviceFields
        .where((f) => f.fieldType == FieldType.file)
        .toList();
    if (fileFields.isEmpty &&
        (widget.service.requiresDocuments || widget.service.requiresFiles)) {
      return [
        ServiceField(
          id: 'default_documents',
          serviceId: widget.service.id,
          fieldName: 'uploaded_document',
          fieldLabel: 'بارگذاری مدارک مورد نیاز',
          fieldType: FieldType.file,
          isRequired: true,
          placeholder: 'تصویر یا فایل PDF مدارک خود را بارگذاری کنید',
          validationRules: const {},
          options: const [],
          sortOrder: 0,
          createdAt: DateTime.now(),
        ),
      ];
    }
    return fileFields;
  }

  // Check if documents step is needed
  bool get _needsDocumentsStep => _effectiveFileFields.isNotEmpty;

  // Get total steps count
  int get _totalSteps => _needsDocumentsStep ? 3 : 2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.service.title),
        centerTitle: true,
      ),
      body: _isLoading
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Progress Bar Shimmer
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const ShimmerLoading.circular(size: 40),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: AppTheme.borderSubtle(context),
                        ),
                      ),
                      const ShimmerLoading.circular(size: 40),
                    ],
                  ),
                  const SizedBox(height: 40),
                  // Form Fields Shimmer
                  ShimmerLoading.rectangular(
                    height: 56,
                    width: double.infinity,
                    shapeBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ShimmerLoading.rectangular(
                    height: 56,
                    width: double.infinity,
                    shapeBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ShimmerLoading.rectangular(
                    height: 56,
                    width: double.infinity,
                    shapeBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const Spacer(),
                  ShimmerLoading.rectangular(
                    height: 50,
                    width: double.infinity,
                    shapeBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                _buildProgressBar(),
                Expanded(
                  child: Form(key: _formKey, child: _buildCurrentStep()),
                ),
                _buildBottomBar(),
              ],
            ),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        border: Border(
          bottom: BorderSide(color: AppTheme.borderSubtle(context)),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Row(
        children: [
          _buildStepIndicator(0, 'اطلاعات'),
          _buildConnector(0),
          if (_needsDocumentsStep) ...[
            _buildStepIndicator(1, 'مدارک'),
            _buildConnector(1),
            _buildStepIndicator(2, 'بررسی'),
          ] else
            _buildStepIndicator(1, 'بررسی'),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(int step, String label) {
    final isActive = _currentStep >= step;
    final isCurrent = _currentStep == step;

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isActive
                ? AppTheme.snappPrimary
                : AppTheme.surfaceSubtle(context),
            shape: BoxShape.circle,
            border: isActive
                ? null
                : Border.all(color: AppTheme.borderSubtle(context)),
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: AppTheme.snappPrimary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: isActive
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : Text(
                    PersianUtils.toPersianDigits('${step + 1}'),
                    style: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontWeight: FontWeight.bold,
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive
                ? AppTheme.textPrimary(context)
                : AppTheme.textSecondary(context),
            fontFamily: AppTheme.persianFont,
          ),
        ),
      ],
    );
  }

  Widget _buildConnector(int step) {
    final isActive = _currentStep > step;
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 22, left: 4, right: 4),
        color: isActive ? AppTheme.snappPrimary : AppTheme.borderSubtle(context),
      ),
    );
  }

  Widget _buildCurrentStep() {
    if (_needsDocumentsStep) {
      switch (_currentStep) {
        case 0:
          return _buildInfoStep();
        case 1:
          return _buildDocumentsStep();
        case 2:
          return _buildReviewStep();
        default:
          return Container();
      }
    } else {
      switch (_currentStep) {
        case 0:
          return _buildInfoStep();
        case 1:
          return _buildReviewStep();
        default:
          return Container();
      }
    }
  }

  Widget _buildInfoStep() {
    // Filter non-file fields for the info step
    final nonFileFields = _serviceFields
        .where((f) => f.fieldType != FieldType.file)
        .toList();
    final hasBuiltinFields =
        widget.service.requiresNationalId ||
        widget.service.requiresPersonalCode ||
        widget.service.requiresAddress ||
        widget.service.requiresBirthDate;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildServiceSummaryCard(),
        const SizedBox(height: 18),
        Text(
          'اطلاعات درخواست',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'لطفاً اطلاعات مورد نیاز را با دقت وارد کنید',
          style: Theme.of(
            context,
          ).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),

        if (widget.service.requiresNationalId)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextFormField(
              decoration: const InputDecoration(
                labelText: 'کد ملی (۱۰ رقمی)',
                hintText: 'مثلاً ۰۰۱۲۳۴۵۶۷۸',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              keyboardType: TextInputType.number,
              initialValue: _formData['national_id']?.toString(),
              onSaved: (v) => _formData['national_id'] =
                  PersianUtils.toEnglishDigits((v ?? '').trim()),
              validator: (v) {
                final clean = PersianUtils.toEnglishDigits((v ?? '').trim());
                if (clean.isEmpty) return 'کد ملی الزامی است';
                if (!RegExp(r'^\d{10}$').hasMatch(clean)) {
                  return 'کد ملی باید ۱۰ رقم باشد';
                }
                return null;
              },
            ),
          ),

        if (widget.service.requiresPersonalCode)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextFormField(
              decoration: const InputDecoration(
                labelText: 'کد پرسنلی / شماره دانشجویی',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
              initialValue: _formData['personal_code']?.toString(),
              onSaved: (v) => _formData['personal_code'] =
                  PersianUtils.toEnglishDigits((v ?? '').trim()),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'این فیلد الزامی است' : null,
            ),
          ),

        if (widget.service.requiresBirthDate)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate:
                      _formData['birth_date'] as DateTime? ??
                      DateTime(1995, 1, 1),
                  firstDate: DateTime(1920),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() => _formData['birth_date'] = picked);
                }
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'تاریخ تولد',
                  prefixIcon: Icon(Icons.cake_outlined),
                ),
                child: Text(
                  _formData['birth_date'] is DateTime
                      ? PersianUtils.formatJalaliDate(
                          _formData['birth_date'] as DateTime,
                        )
                      : 'انتخاب تاریخ تولد',
                  style: TextStyle(
                    color: _formData['birth_date'] is DateTime
                        ? AppTheme.textPrimary(context)
                        : AppTheme.textSecondary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
              ),
            ),
          ),

        if (widget.service.requiresAddress)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextFormField(
              decoration: const InputDecoration(
                labelText: 'آدرس کامل و کد پستی',
                prefixIcon: Icon(Icons.location_on_outlined),
                alignLabelWithHint: true,
              ),
              maxLines: 3,
              initialValue: _formData['address']?.toString(),
              onSaved: (v) => _formData['address'] = (v ?? '').trim(),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'آدرس الزامی است' : null,
            ),
          ),

        // Dynamic Fields - render ALL from service.fields (non-file)
        if (nonFileFields.isNotEmpty) ...nonFileFields.map(_buildDynamicField),

        if (!hasBuiltinFields && nonFileFields.isEmpty)
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'توضیحات تکمیلی (اختیاری)',
              hintText: 'هر نکته‌ای که کارشناس باید بداند را بنویسید',
              prefixIcon: Icon(Icons.notes_rounded),
              alignLabelWithHint: true,
            ),
            maxLines: 3,
            initialValue: _formData['description']?.toString(),
            onSaved: (v) {
              if ((v ?? '').trim().isNotEmpty) {
                _formData['description'] = v!.trim();
              }
            },
          ),
      ],
    );
  }

  Widget _buildDocumentsStep() {
    final fileFields = _effectiveFileFields;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'بارگذاری مدارک',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'لطفاً مدارک مورد نیاز را بارگذاری کنید',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
        ),
        const SizedBox(height: 24),

        ...fileFields.map(_buildFileField),
      ],
    );
  }

  Widget _buildReviewStep() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'بررسی و ارسال',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'لطفاً اطلاعات را بررسی کنید',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
        ),
        const SizedBox(height: 24),

        if (widget.service.requiresNationalId &&
            (_formData['national_id']?.toString().isNotEmpty ?? false))
          _buildReviewCard('کد ملی', _formData['national_id'].toString()),
        if (widget.service.requiresPersonalCode &&
            (_formData['personal_code']?.toString().isNotEmpty ?? false))
          _buildReviewCard(
            'کد پرسنلی / دانشجویی',
            _formData['personal_code'].toString(),
          ),
        if (widget.service.requiresBirthDate &&
            _formData['birth_date'] is DateTime)
          _buildReviewCard(
            'تاریخ تولد',
            PersianUtils.formatJalaliDate(_formData['birth_date'] as DateTime),
          ),
        if (widget.service.requiresAddress &&
            (_formData['address']?.toString().isNotEmpty ?? false))
          _buildReviewCard('آدرس', _formData['address'].toString()),

        // Show all entered field data
        ..._serviceFields.where((f) => f.fieldType != FieldType.file).map((
          field,
        ) {
          final value = _formData[field.fieldName];
          if (value == null || (value is String && value.isEmpty)) {
            return const SizedBox.shrink();
          }

          String displayValue = value.toString();
          if (value is DateTime) {
            displayValue = PersianUtils.formatJalaliDate(value);
          } else if (value is bool) {
            displayValue = value ? 'بله' : 'خیر';
          }

          return _buildReviewCard(field.fieldLabel, displayValue);
        }),

        const SizedBox(height: 16),
        Text(
          'مدارک پیوست شده:',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        if (_uploadedFileUrls.isEmpty)
          const Text('بدون فایل پیوست', style: TextStyle(color: Colors.grey)),
        ..._uploadedFileUrls.entries.map((e) {
          final fieldLabel =
              _serviceFields
                  .where((f) => f.fieldName == e.key)
                  .map((f) => f.fieldLabel)
                  .firstOrNull ??
              e.key;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(
                Icons.attach_file,
                color: AppTheme.snappPrimary,
              ),
              title: Text(fieldLabel),
              trailing: const Icon(Icons.check_circle, color: Colors.green),
            ),
          );
        }),

        if (widget.service.isPaidService && widget.service.effectiveCost > 0) ...[
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange[200]!),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.monetization_on, color: Colors.orange),
                    const SizedBox(width: 8),
                    const Text(
                      'هزینه سرویس',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      PersianUtils.formatToman(widget.service.effectiveCost),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'با تایید نهایی، به درگاه پرداخت هدایت خواهید شد.',
                  style: TextStyle(fontSize: 12, color: Colors.orange),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildServiceSummaryCard() {
    final s = widget.service;
    final hasCost = s.isPaidService && s.effectiveCost > 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSubtle(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ServiceIcon(
            imageUrl: s.imageUrl,
            iconName: s.icon,
            containerSize: 56,
            size: 26,
            borderRadius: 16,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppTheme.textPrimary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
                if (s.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    s.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppTheme.textSecondary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _summaryPill(
                      Icons.schedule_rounded,
                      'زمان تقریبی: ${PersianUtils.toPersianDigits('${s.processingTimeDays}')} روز کاری',
                      AppTheme.accentBlue,
                    ),
                    _summaryPill(
                      Icons.payments_outlined,
                      hasCost
                          ? PersianUtils.formatToman(s.effectiveCost)
                          : 'برآورد پس از بررسی',
                      AppTheme.snappPrimary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryPill(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
              fontFamily: AppTheme.persianFont,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final isLastStep = _currentStep == _totalSteps - 1;
    final hasCost =
        widget.service.isPaidService && widget.service.effectiveCost > 0;

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        border: Border(top: BorderSide(color: AppTheme.borderSubtle(context))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasCost)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.snappPrimary.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.payments_rounded,
                    size: 17,
                    color: AppTheme.snappPrimary,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'هزینه انجام خدمت:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    PersianUtils.formatToman(widget.service.effectiveCost),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.snappPrimary,
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              if (_currentStep > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _prevStep,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('مرحله قبل'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _nextStep,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(isLastStep ? 'ثبت نهایی درخواست' : 'مرحله بعد'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (!_formKey.currentState!.validate()) return;
      _formKey.currentState!.save();
      if (widget.service.requiresBirthDate &&
          _formData['birth_date'] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لطفاً تاریخ تولد را انتخاب کنید')),
        );
        return;
      }
    }

    // Check for required files in documents step
    if (_needsDocumentsStep && _currentStep == 1) {
      final requiredFiles = _effectiveFileFields.where((f) => f.isRequired);
      for (var f in requiredFiles) {
        if (!_uploadedFileUrls.containsKey(f.fieldName)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('لطفاً ${f.fieldLabel} را بارگذاری نهایی کنید')),
          );
          return;
        }
      }
    }

    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _submitForm();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) setState(() => _currentStep--);
  }

  Widget _buildDynamicField(ServiceField field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _buildFieldByType(field),
    );
  }

  Widget _buildFieldByType(ServiceField field) {
    switch (field.fieldType) {
      case FieldType.text:
        return TextFormField(
          decoration: InputDecoration(
            labelText: field.fieldLabel,
            hintText: field.placeholder,
            prefixIcon: const Icon(Icons.text_fields),
          ),
          initialValue: _formData[field.fieldName]?.toString(),
          onSaved: (v) => _formData[field.fieldName] = v,
          validator: field.isRequired
              ? (v) =>
                    v?.isEmpty == true ? '${field.fieldLabel} الزامی است' : null
              : null,
        );

      case FieldType.email:
        return TextFormField(
          decoration: InputDecoration(
            labelText: field.fieldLabel,
            hintText: field.placeholder ?? 'example@email.com',
            prefixIcon: const Icon(Icons.email_outlined),
          ),
          keyboardType: TextInputType.emailAddress,
          initialValue: _formData[field.fieldName]?.toString(),
          onSaved: (v) => _formData[field.fieldName] = v,
          validator: field.isRequired
              ? (v) {
                  if (v?.isEmpty == true) {
                    return '${field.fieldLabel} الزامی است';
                  }
                  if (!RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  ).hasMatch(v ?? '')) {
                    return 'ایمیل نامعتبر است';
                  }
                  return null;
                }
              : null,
        );

      case FieldType.phone:
        return TextFormField(
          decoration: InputDecoration(
            labelText: field.fieldLabel,
            hintText: field.placeholder ?? '09123456789',
            prefixIcon: const Icon(Icons.phone_outlined),
          ),
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(11),
          ],
          initialValue: _formData[field.fieldName]?.toString(),
          onSaved: (v) => _formData[field.fieldName] = v,
          validator: field.isRequired
              ? (v) {
                  if (v?.isEmpty == true) {
                    return '${field.fieldLabel} الزامی است';
                  }
                  if (!RegExp(r'^09\d{9}$').hasMatch(v ?? '')) {
                    return 'شماره موبایل نامعتبر است';
                  }
                  return null;
                }
              : null,
        );

      case FieldType.number:
        return TextFormField(
          decoration: InputDecoration(
            labelText: field.fieldLabel,
            hintText: field.placeholder,
            prefixIcon: const Icon(Icons.numbers),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          initialValue: _formData[field.fieldName]?.toString(),
          onSaved: (v) => _formData[field.fieldName] = v,
          validator: field.isRequired
              ? (v) =>
                    v?.isEmpty == true ? '${field.fieldLabel} الزامی است' : null
              : null,
        );

      case FieldType.textarea:
        return TextFormField(
          decoration: InputDecoration(
            labelText: field.fieldLabel,
            hintText: field.placeholder,
            prefixIcon: const Icon(Icons.notes),
            alignLabelWithHint: true,
          ),
          maxLines: 4,
          initialValue: _formData[field.fieldName]?.toString(),
          onSaved: (v) => _formData[field.fieldName] = v,
          validator: field.isRequired
              ? (v) =>
                    v?.isEmpty == true ? '${field.fieldLabel} الزامی است' : null
              : null,
        );

      case FieldType.select:
        return _buildDropdownField(field);

      case FieldType.date:
        return _buildDateField(field);

      case FieldType.checkbox:
        return _buildCheckboxField(field);

      case FieldType.file:
        // File fields are handled in documents step
        return const SizedBox.shrink();
    }
  }

  Widget _buildDropdownField(ServiceField field) {
    final options = field.options.map((e) => e.toString()).toList();
    final currentValue = _formData[field.fieldName]?.toString();

    return DropdownButtonFormField<String>(
      initialValue: options.contains(currentValue) ? currentValue : null,
      decoration: InputDecoration(
        labelText: field.fieldLabel,
        prefixIcon: const Icon(Icons.arrow_drop_down_circle_outlined),
      ),
      items: options.map((option) {
        return DropdownMenuItem<String>(value: option, child: Text(option));
      }).toList(),
      onChanged: (val) {
        setState(() => _formData[field.fieldName] = val);
      },
      onSaved: (val) => _formData[field.fieldName] = val,
      validator: field.isRequired
          ? (val) => (val == null || val.isEmpty)
                ? '${field.fieldLabel} الزامی است'
                : null
          : null,
    );
  }

  Widget _buildDateField(ServiceField field) {
    final selectedDate = _formData[field.fieldName] as DateTime?;
    String displayText = field.placeholder ?? 'انتخاب تاریخ';

    if (selectedDate != null) {
      final jalali = Jalali.fromDateTime(selectedDate);
      displayText = '${jalali.year}/${jalali.month}/${jalali.day}';
    }

    return InkWell(
      onTap: () => _selectDate(field),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: field.fieldLabel,
          prefixIcon: const Icon(Icons.calendar_today),
        ),
        child: Text(
          displayText,
          style: TextStyle(
            color: selectedDate != null ? Colors.black : Colors.grey[400],
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate(ServiceField field) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _formData[field.fieldName] as DateTime? ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() => _formData[field.fieldName] = picked);
    }
  }

  Widget _buildCheckboxField(ServiceField field) {
    final isChecked = _formData[field.fieldName] == true;

    return CheckboxListTile(
      title: Text(field.fieldLabel),
      subtitle: field.placeholder != null ? Text(field.placeholder!) : null,
      value: isChecked,
      onChanged: (val) {
        setState(() => _formData[field.fieldName] = val ?? false);
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: AppTheme.snappPrimary,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildFileField(ServiceField field) {
    final uploadedUrl = _uploadedFileUrls[field.fieldName];
    final selectedFile = _selectedFiles[field.fieldName];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSubtle(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                field.fieldLabel,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (field.isRequired)
                const Text(' *', style: TextStyle(color: Colors.red)),
            ],
          ),
          const SizedBox(height: 12),

          if (uploadedUrl != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'فایل با موفقیت آپلود شد',
                      style: TextStyle(color: Colors.green),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.green),
                    onPressed: () => setState(
                      () => _uploadedFileUrls.remove(field.fieldName),
                    ),
                  ),
                ],
              ),
            )
          else if (selectedFile != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.insert_drive_file,
                color: AppTheme.snappPrimary,
              ),
              title: Text(selectedFile.path.split('/').last),
              subtitle: Text(
                '${(selectedFile.lengthSync() / 1024).toStringAsFixed(0)} KB',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () =>
                    setState(() => _selectedFiles.remove(field.fieldName)),
              ),
            )
          else ...[
            VistaDashedBox(
              color: AppTheme.snappPrimary.withValues(alpha: 0.45),
              borderRadius: 14,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickFile(field),
                        icon: const Icon(Icons.upload_file_rounded, size: 19),
                        label: const Text('انتخاب فایل'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _showDigitalSafePicker(field),
                        icon: const Icon(Icons.folder_special_rounded, size: 19),
                        label: const Text('گاوصندوق'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.snappPrimary.withValues(
                            alpha: 0.14,
                          ),
                          foregroundColor: AppTheme.snappPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (selectedFile != null && uploadedUrl == null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _uploadFile(field),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('آپلود نهایی'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showDigitalSafePicker(ServiceField field) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final docsState = ref.watch(documentsProvider);

          return Container(
            padding: const EdgeInsets.all(16),
            height: 400,
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'انتخاب از گاوصندوق',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                if (docsState.isLoading)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (docsState.documents.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'سندی یافت نشد',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: docsState.documents.length,
                      itemBuilder: (ctx, i) {
                        final doc = docsState.documents[i];
                        return ListTile(
                          leading: Icon(
                            doc.fileType == 'pdf'
                                ? Icons.picture_as_pdf
                                : Icons.image,
                            color: AppTheme.snappPrimary,
                          ),
                          title: Text(doc.title),
                          onTap: () {
                            setState(() {
                              _uploadedFileUrls[field.fieldName] = doc.fileUrl;
                            });
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickFile(ServiceField field) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text('انتخاب فایل', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.image, color: Colors.blue),
              title: const Text('گالری تصاویر'),
              onTap: () async {
                Navigator.pop(ctx);
                final picker = ImagePicker();
                final image = await picker.pickImage(
                  source: ImageSource.gallery,
                );
                if (image != null) {
                  setState(
                    () => _selectedFiles[field.fieldName] = File(image.path),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.green),
              title: const Text('دوربین'),
              onTap: () async {
                Navigator.pop(ctx);
                final picker = ImagePicker();
                final image = await picker.pickImage(
                  source: ImageSource.camera,
                );
                if (image != null) {
                  setState(
                    () => _selectedFiles[field.fieldName] = File(image.path),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.insert_drive_file,
                color: Colors.orange,
              ),
              title: const Text('فایل (PDF/Doc)'),
              onTap: () async {
                Navigator.pop(ctx);
                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['pdf', 'doc', 'docx'],
                );
                if (result != null && result.files.single.path != null) {
                  setState(
                    () => _selectedFiles[field.fieldName] = File(
                      result.files.single.path!,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadFile(ServiceField field) async {
    final file = _selectedFiles[field.fieldName];
    if (file == null) return;
    final sizeBytes = await file.length();
    if (sizeBytes > widget.service.maxFileSizeMb * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حجم فایل بیش از حد مجاز (${widget.service.maxFileSizeMb} مگابایت) است',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    final ext = file.path.contains('.')
        ? '.${file.path.split('.').last.toLowerCase()}'
        : '';
    try {
      setState(() => _isSubmitting = true);
      final url = await ArvanUploadService.uploadFile(
        file,
        'tickets/${widget.service.id}',
        customFileName:
            '${field.fieldName}_${DateTime.now().millisecondsSinceEpoch}$ext',
      );
      setState(() => _uploadedFileUrls[field.fieldName] = url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطا در آپلود: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitForm() async {
    bool payWithWallet = false;
    String? paymentId;
    final cost = widget.service.effectiveCost;

    if (widget.service.isPaidService && cost > 0) {
      await ref.read(walletProvider.notifier).refreshBalance();
      final choice = await _showPaymentDialog();
      if (choice == null) return;
      if (choice == 'wallet') {
        payWithWallet = true;
      } else if (choice == 'bazaar') {
        final paymentRes = await ServicePaymentService().payForService(
          widget.service,
        );
        if (!paymentRes.isSuccess) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(paymentRes.message),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
        paymentId = paymentRes.data?['paymentId']?.toString();
      }
    }

    try {
      setState(() => _isSubmitting = true);

      final authState = ref.read(authProvider);
      final userName = authState.fullName ?? 'کاربر';
      final autoTitle = '${widget.service.title} - $userName';

      final description =
          _formData['description']?.toString() ?? 'ارسال شده از طریق اپلیکیشن';

      final serializableFields = <String, dynamic>{};
      _formData.forEach((key, value) {
        if (key == 'national_id' ||
            key == 'personal_code' ||
            key == 'address' ||
            key == 'birth_date' ||
            key == 'description') {
          return;
        }
        serializableFields[key] =
            value is DateTime ? value.toIso8601String() : value;
      });

      final uploadedFilesList = _uploadedFileUrls.entries.map((entry) {
        final label = _effectiveFileFields
                .where((f) => f.fieldName == entry.key)
                .map((f) => f.fieldLabel)
                .firstOrNull ??
            entry.key;
        return {'field': entry.key, 'name': label, 'url': entry.value};
      }).toList();

      await _ticketService.createTicket(
        serviceId: widget.service.id,
        serviceTitle: widget.service.title,
        title: autoTitle,
        description: description,
        nationalId: _formData['national_id']?.toString(),
        personalCode: _formData['personal_code']?.toString(),
        address: _formData['address']?.toString(),
        birthDate: _formData['birth_date'] is DateTime
            ? _formData['birth_date'] as DateTime
            : null,
        dynamicFields: serializableFields,
        uploadedFiles: uploadedFilesList,
        details: {'cost': cost},
        payWithWallet: payWithWallet,
        paymentId: paymentId,
      );

      ref.invalidate(myTicketsProvider);
      await ref.read(walletProvider.notifier).refreshBalance();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('درخواست با موفقیت ثبت شد'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطا: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<String?> _showPaymentDialog() async {
    final balance = ref.read(walletProvider).balance;
    final cost = widget.service.effectiveCost;
    final hasEnough = balance >= cost;

    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('پرداخت هزینه خدمت'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'مبلغ ${PersianUtils.formatToman(cost)} برای ثبت این درخواست لازم است.',
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: hasEnough ? Colors.green[50] : Colors.orange[50],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('موجودی کیف پول:', style: TextStyle(fontSize: 13)),
                  Text(
                    PersianUtils.formatToman(balance),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: hasEnough ? Colors.green[800] : Colors.orange[800],
                    ),
                  ),
                ],
              ),
            ),
            if (!hasEnough) ...[
              const SizedBox(height: 8),
              const Text(
                'موجودی کیف پول کافی نیست. می‌توانید کیف پول را شارژ کنید.',
                style: TextStyle(fontSize: 12, color: Colors.red),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
          if (!hasEnough)
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, '/billing');
              },
              child: const Text('افزایش موجودی'),
            ),
          if (widget.service.bazaarSku != null &&
              widget.service.bazaarSku!.isNotEmpty)
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, 'bazaar'),
              child: const Text('پرداخت کافه‌بازار'),
            ),
          ElevatedButton(
            onPressed: hasEnough ? () => Navigator.pop(ctx, 'wallet') : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('پرداخت از کیف پول'),
          ),
        ],
      ),
    );
  }
}

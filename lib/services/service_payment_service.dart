import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/service_model.dart';
import 'bazaar_payment_platform.dart';
import '../config/payment_config.dart';

class ServicePaymentService {
  static final ServicePaymentService _instance =
      ServicePaymentService._internal();
  factory ServicePaymentService() => _instance;
  ServicePaymentService._internal();

  static const String _servicePaymentsKey = 'service_payments';

  // Stream controllers for payment events
  final StreamController<ServicePaymentResponse> _paymentController =
      StreamController<ServicePaymentResponse>.broadcast();

  Stream<ServicePaymentResponse> get paymentStream => _paymentController.stream;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  // Supabase client
  final SupabaseClient _supabase = Supabase.instance.client;

  // Native Platform Interface
  final BazaarPaymentPlatform _bazaarPlatform = BazaarPaymentPlatform.instance;

  // List of paid services (for local cache)
  List<String> _paidServices = [];
  List<String> get paidServices => List.unmodifiable(_paidServices);

  /// Initialize service payment
  Future<bool> initialize() async {
    try {
      if (_isInitialized) return true;

      // Initialize Native Bazaar SDK
      final connected = await _bazaarPlatform.initialize(
        PaymentConfig.bazaarRsaKey,
      );
      if (!connected) {
        _paymentController.add(
          ServicePaymentResponse.error('Failed to connect to Bazaar Service'),
        );
        return false;
      }

      _isInitialized = true;
      await _loadPaidServices();
      await _syncWithDatabase();

      _paymentController.add(
        ServicePaymentResponse.success(
          'Service payment initialized successfully',
        ),
      );
      return true;
    } catch (e) {
      _paymentController.add(
        ServicePaymentResponse.error(
          'Service payment initialization error: $e',
        ),
      );
      return false;
    }
  }

  /// Check if service payment is available (Bazaar installed/supported)
  Future<bool> isPaymentAvailable() async {
    // If we initialized successfully, it means Bazaar is available/connected.
    // Could also add a specific isInstalled check if Platform allowed.
    return _isInitialized;
  }

  /// Pay for a service
  Future<ServicePaymentResponse> payForService(Service service) async {
    try {
      if (!_isInitialized) {
        final initResult = await initialize();
        if (!initResult) {
          return ServicePaymentResponse.error('Payment not initialized');
        }
      }

      // Check if service is already paid locally
      if (_paidServices.contains(service.id)) {
        return ServicePaymentResponse.error('Service already paid');
      }

      // Determine SKU
      // Use dynamic SKU from service definition
      final sku = service.bazaarSku;

      if (sku == null || sku.isEmpty) {
        return ServicePaymentResponse.error('Service SKU is missing');
      }

      // 1. Create payment "intent" record in Supabase (Pending)
      final paymentId = await _createPaymentRecord(service, sku);
      if (paymentId == null) {
        return ServicePaymentResponse.error('Failed to create payment record');
      }

      // 2. Launch Bazaar Purchase Flow
      // Payload can be paymentId to verify later if needed, but usually we just need matching tokens
      final payload = paymentId;

      final purchaseResult = await _bazaarPlatform.purchaseProduct(
        sku,
        payload,
      );

      // 3. Verify and Confirm Payment via Edge Function
      final purchaseToken = purchaseResult['purchaseToken'] as String;
      final productId = purchaseResult['productId'] as String;
      // final packageName = purchaseResult['packageName'] as String; // Optional validation

      final verificationSuccess = await _verifyAndConfirmPayment(
        paymentId,
        purchaseToken,
        productId,
      );

      if (verificationSuccess) {
        // Consumption logic if these are "consumable" services (allow buying again).
        // If they are "Permanent" unlocks, DO NOT consume.
        // Assuming "Service Payment" is per-request, so it IS consumable?
        // Let's assume Consumable for now so they can pay for another request next time.
        try {
          await _bazaarPlatform.consumeProduct(purchaseToken);
        } catch (e) {
          debugPrint(
            "Warning: Failed to consume product after successful verification: $e",
          );
          // We explicitly decide NOT to fail the whole process here,
          // because the user PAID and we verified it.
        }

        await _addPaidService(service.id);

        final response = ServicePaymentResponse.success(
          'Service payment completed successfully',
          data: purchaseResult,
        );
        _paymentController.add(response);
        return response;
      } else {
        await _markPaymentFailed(paymentId);
        final response = ServicePaymentResponse.error(
          'Payment verification failed',
        );
        _paymentController.add(response);
        return response;
      }
    } catch (e) {
      _paymentController.add(
        ServicePaymentResponse.error('Service payment error: $e'),
      );
      return ServicePaymentResponse.error('Service payment error: $e');
    }
  }

  /// Create payment record in Supabase (RPC)
  Future<String?> _createPaymentRecord(Service service, String sku) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final response = await _supabase.rpc(
        'create_service_payment',
        params: {
          'p_user_id': user.id,
          'p_service_id': service.id,
          'p_service_title': service.title,
          'p_amount': service.costAmount,
          'p_product_id': sku,
          'p_metadata': {
            'service_description': service.description,
            'processing_time_days': service.processingTimeDays,
            'client_os': 'android',
          },
        },
      );

      return response.toString();
    } catch (e) {
      debugPrint('Error creating payment record: $e');
      return null;
    }
  }

  /// Verify and Confirm payment using Edge Function
  Future<bool> _verifyAndConfirmPayment(
    String paymentId,
    String purchaseToken,
    String productId,
  ) async {
    try {
      final response = await _supabase.functions.invoke(
        'verify-bazaar-payment',
        body: {
          'payment_id': paymentId,
          'purchase_token': purchaseToken,
          'product_id': productId,
          // 'package_name': 'ir.immrit.vista_net', // Optional, defaults in function
        },
      );

      if (response.status == 200) {
        final data = response.data;
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      debugPrint('Error verifying payment: $e');
      return false;
    }
  }

  /// Mark payment as failed in Supabase
  Future<void> _markPaymentFailed(String paymentId) async {
    try {
      await _supabase
          .from('service_payments')
          .update({
            'payment_status': 'failed',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', paymentId);
    } catch (e) {
      debugPrint('Error marking payment as failed: $e');
    }
  }

  /// Check if a service is paid (from local cache)
  bool isServicePaid(String serviceId) {
    return _paidServices.contains(serviceId);
  }

  /// Get payment status for a service
  ServicePaymentStatus getServicePaymentStatus(String serviceId) {
    if (_paidServices.contains(serviceId)) {
      return ServicePaymentStatus.paid;
    }
    return ServicePaymentStatus.unpaid;
  }

  /// Get user's payment history
  Future<List<ServicePaymentInfo>> getUserPaymentHistory() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return [];

      final response = await _supabase
          .from('service_payments')
          .select('*')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      return (response as List)
          .map(
            (json) =>
                ServicePaymentInfo.fromJson(Map<String, dynamic>.from(json)),
          )
          .toList();
    } catch (e) {
      debugPrint('Error getting payment history: $e');
      return [];
    }
  }

  /// Sync local cache with database
  Future<void> _syncWithDatabase() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      // Get all paid services from database
      final response = await _supabase.rpc(
        'check_service_payment_status',
        // NOTE: This rpc check is one-by-one in the schema example.
        // Better to just query table for all 'paid'
      );

      // Since current RPC is for single check, let's use direct query
      final paidResponse = await _supabase
          .from('service_payments')
          .select('service_id')
          .eq('user_id', user.id)
          .eq('payment_status', 'paid');

      final paidServicesFromDb = (paidResponse as List)
          .map((json) => json['service_id'] as String)
          .toList();

      _paidServices = paidServicesFromDb;
      await _savePaidServices();
    } catch (e) {
      debugPrint('Error syncing with database: $e');
    }
  }

  /// Add paid service to local storage
  Future<void> _addPaidService(String serviceId) async {
    if (!_paidServices.contains(serviceId)) {
      _paidServices.add(serviceId);
      await _savePaidServices();
    }
  }

  /// Save paid services to SharedPreferences
  Future<void> _savePaidServices() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_servicePaymentsKey, _paidServices);
  }

  /// Load paid services from SharedPreferences
  Future<void> _loadPaidServices() async {
    final prefs = await SharedPreferences.getInstance();
    _paidServices = prefs.getStringList(_servicePaymentsKey) ?? [];
  }

  /// Dispose resources
  void dispose() {
    _paymentController.close();
  }
}

/// Service payment response model
class ServicePaymentResponse {
  final bool isSuccess;
  final String message;
  final dynamic data;

  ServicePaymentResponse({
    required this.isSuccess,
    required this.message,
    this.data,
  });

  factory ServicePaymentResponse.success(String message, {dynamic data}) {
    return ServicePaymentResponse(
      isSuccess: true,
      message: message,
      data: data,
    );
  }

  factory ServicePaymentResponse.error(String message) {
    return ServicePaymentResponse(isSuccess: false, message: message);
  }
}

/// Service payment status enum
enum ServicePaymentStatus { paid, unpaid, pending }

/// Service payment info model
class ServicePaymentInfo {
  final String serviceId;
  final String serviceTitle;
  final double amount;
  final ServicePaymentStatus status;
  final DateTime? paymentDate;
  final String? purchaseToken;

  ServicePaymentInfo({
    required this.serviceId,
    required this.serviceTitle,
    required this.amount,
    required this.status,
    this.paymentDate,
    this.purchaseToken,
  });

  factory ServicePaymentInfo.fromJson(Map<String, dynamic> json) {
    return ServicePaymentInfo(
      serviceId: json['service_id'] ?? '',
      serviceTitle: json['service_title'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      status: ServicePaymentStatus.values.firstWhere(
        (e) => e.name == json['payment_status'],
        orElse: () => ServicePaymentStatus.unpaid,
      ),
      paymentDate:
          json['created_at'] !=
              null // Using created_at or confirmed_at
          ? DateTime.parse(json['confirmed_at'] ?? json['created_at'])
          : null,
      purchaseToken: json['purchase_token'],
    );
  }
}

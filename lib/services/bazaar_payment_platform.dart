import 'package:flutter/services.dart';

class BazaarPaymentPlatform {
  static const MethodChannel _channel = MethodChannel(
    'ir.immrit.vista_net/bazaar_payment',
  );

  static final BazaarPaymentPlatform instance = BazaarPaymentPlatform._();
  BazaarPaymentPlatform._();

  /// Initialize Bazaar connection
  Future<bool> initialize(String rsaKey) async {
    try {
      final bool? result = await _channel.invokeMethod('initialize', {
        'rsaKey': rsaKey,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to initialize Bazaar: ${e.message}');
    }
  }

  /// Purchase a product
  Future<Map<String, dynamic>> purchaseProduct(
    String productId,
    String payload,
  ) async {
    try {
      final Map<dynamic, dynamic>? result = await _channel
          .invokeMapMethod<dynamic, dynamic>('purchaseProduct', {
            'productId': productId,
            'payload': payload,
          });

      if (result == null) {
        throw Exception('Purchase result is null');
      }

      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      // Re-throw platform exceptions to be handled by UI
      throw Exception('${e.message ?? "Purchase failed"}');
    }
  }

  /// Subscribe to a product
  Future<Map<String, dynamic>> subscribeProduct(
    String productId,
    String payload,
  ) async {
    try {
      final Map<dynamic, dynamic>? result = await _channel
          .invokeMapMethod<dynamic, dynamic>('subscribeProduct', {
            'productId': productId,
            'payload': payload,
          });

      if (result == null) {
        throw Exception('Subscription result is null');
      }

      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      throw Exception('${e.message ?? "Subscription failed"}');
    }
  }

  /// Consume a product
  Future<bool> consumeProduct(String purchaseToken) async {
    try {
      final bool? result = await _channel.invokeMethod('consumeProduct', {
        'purchaseToken': purchaseToken,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to consume product: ${e.message}');
    }
  }

  /// Query purchased products
  Future<List<Map<String, dynamic>>> queryPurchasedProducts() async {
    try {
      final List<dynamic>? result = await _channel.invokeListMethod<dynamic>(
        'queryPurchasedProducts',
      );

      if (result == null) return [];

      return result.map((item) => Map<String, dynamic>.from(item)).toList();
    } on PlatformException catch (e) {
      throw Exception('Failed to query products: ${e.message}');
    }
  }

  // TODO: Add disconnect if needed, though usually managed by Lifecycle
  Future<void> disconnect() async {
    try {
      await _channel.invokeMethod('disconnect');
    } catch (_) {}
  }
}

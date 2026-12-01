class PaymentConfig {
  // Replace with your actual RSA Key from Bazaar Developer Panel
  static const String bazaarRsaKey =
      'MIHNMA0GCSqGSIb3DQEBAQUAA4G7ADCBtwKBrwCR7x6Cl8DMPxmiiwHsx5Rgvjm8bY3pWtM8sJPK1UW8JSxTrns3epotV/IhatgbWWUoOdzpTLMSoCPd0LBCFE7aupOk9b65CTUGGo+gU2937JDtrEvpdD/KwPlPIuaENHgvh9dq4ou9mgTQaR5d/2LptM8kd7X0IAhAZcci5WIfX4STlhru2iCbIFoeE1YmDh1oCVL+Mhyl9mAas4fBT6bg5iJX50Vk8InGCAJrQB0CAwEAAQ==';

  // Product IDs (SKUs) defined in Bazaar Developer Panel
  // These are examples. Map your actual Service Types/Costs to these SKUs.
  static const String skuPremiumService = 'premium_service';
  static const String skuVipService = 'vip_service';

  // Helper to map a service cost or type to a Bazaar SKU
  static String getSkuForService(double amount, String serviceId) {
    // Example logic:
    // This needs to be adapted to how you defined products in Bazaar.
    // If you have fixed price points, map them here.
    if (amount == 50000) return 'service_50k';
    if (amount == 100000) return 'service_100k';

    // Fallback or dynamic handling (Not supported by Bazaar direct IAP,
    // must be pre-defined products)
    return 'default_service';
  }
}

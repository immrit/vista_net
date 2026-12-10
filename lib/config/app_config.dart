class AppConfig {
  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api-net.coffevista.ir',
  );

  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) {
      return _envApiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }
    return 'https://api-net.coffevista.ir';
  }

  static const String appName = 'Vista Net';
  static const String appVersion = '1.0.0';

  // SMS Configuration
  static const int otpLength = 5;
  static const int otpExpirationMinutes = 5;
  static const int resendCooldownSeconds = 60;

  // File Upload Configuration
  static const int maxFileSizeMB = 10;
  static const List<String> allowedImageTypes = ['jpg', 'jpeg', 'png', 'gif'];
  static const List<String> allowedDocumentTypes = [
    'pdf',
    'doc',
    'docx',
    'txt',
  ];
}

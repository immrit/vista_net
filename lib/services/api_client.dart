import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;

  ApiException(this.statusCode, this.message, {this.code});

  @override
  String toString() => message;
}

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  static const String _accessTokenKey = 'vistanet_access_token';
  static const String _refreshTokenKey = 'vistanet_refresh_token';
  static const String _userJsonKey = 'vistanet_user_json';

  String? _accessToken;
  String? _refreshToken;
  Map<String, dynamic>? _currentUser;
  Completer<bool>? _refreshCompleter;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  Map<String, dynamic>? get currentUser => _currentUser;
  String? get currentUserId => _currentUser?['id']?.toString();
  String? get currentUserRole => _currentUser?['role']?.toString();
  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString(_accessTokenKey);
    _refreshToken = prefs.getString(_refreshTokenKey);
    final userRaw = prefs.getString(_userJsonKey);
    if (userRaw != null && userRaw.isNotEmpty) {
      try {
        _currentUser = jsonDecode(userRaw) as Map<String, dynamic>;
      } catch (_) {}
    }
  }

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    Map<String, dynamic>? user,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    if (user != null) {
      _currentUser = user;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, accessToken);
    await prefs.setString(_refreshTokenKey, refreshToken);
    if (user != null) {
      await prefs.setString(_userJsonKey, jsonEncode(user));
    }
  }

  Future<void> updateCachedUser(Map<String, dynamic> user) async {
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userJsonKey, jsonEncode(user));
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userJsonKey);
  }

  Uri _buildUri(String path, [Map<String, String>? query]) {
    final cleanPath = path.startsWith('/') ? path : '/api/v1/$path';
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$cleanPath');
    if (query != null && query.isNotEmpty) {
      return uri.replace(queryParameters: query);
    }
    return uri;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    bool auth = true,
  }) => _request('GET', path, query: query, auth: auth);

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    bool auth = true,
  }) => _request('POST', path, body: body, auth: auth);

  Future<Map<String, dynamic>> put(
    String path, {
    Object? body,
    bool auth = true,
  }) => _request('PUT', path, body: body, auth: auth);

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? body,
    bool auth = true,
  }) => _request('PATCH', path, body: body, auth: auth);

  Future<Map<String, dynamic>> delete(
    String path, {
    Object? body,
    bool auth = true,
  }) => _request('DELETE', path, body: body, auth: auth);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
    bool retried = false,
  }) async {
    final uri = _buildUri(path, query);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (auth && _accessToken != null && _accessToken!.isNotEmpty)
        'Authorization': 'Bearer $_accessToken',
    };

    final encoded = body == null ? null : jsonEncode(body);
    late http.Response response;
    switch (method) {
      case 'GET':
        response = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 20));
        break;
      case 'POST':
        response = await http
            .post(uri, headers: headers, body: encoded)
            .timeout(const Duration(seconds: 20));
        break;
      case 'PUT':
        response = await http
            .put(uri, headers: headers, body: encoded)
            .timeout(const Duration(seconds: 20));
        break;
      case 'PATCH':
        response = await http
            .patch(uri, headers: headers, body: encoded)
            .timeout(const Duration(seconds: 20));
        break;
      case 'DELETE':
        response = await http
            .delete(uri, headers: headers, body: encoded)
            .timeout(const Duration(seconds: 20));
        break;
      default:
        throw UnsupportedError('Unsupported method $method');
    }

    if (response.statusCode == 401 && auth && !retried && _refreshToken != null) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        return _request(
          method,
          path,
          query: query,
          body: body,
          auth: auth,
          retried: true,
        );
      }
    }

    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        } else {
          decoded = {'data': raw};
        }
      } catch (_) {
        decoded = {'raw': response.body};
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg =
          decoded['error']?.toString() ??
          decoded['message']?.toString() ??
          'خطای سرور (${response.statusCode})';
      throw ApiException(
        response.statusCode,
        msg,
        code: decoded['code']?.toString(),
      );
    }

    return decoded;
  }

  Future<bool> _tryRefresh() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    _refreshCompleter = Completer<bool>();
    try {
      final res = await http
          .post(
            _buildUri('auth/refresh'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh_token': _refreshToken}),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final session = data['session'] as Map<String, dynamic>?;
        final user = data['user'] as Map<String, dynamic>?;
        if (session != null && session['access_token'] != null) {
          await saveSession(
            accessToken: session['access_token'].toString(),
            refreshToken: session['refresh_token'].toString(),
            user: user,
          );
          _refreshCompleter!.complete(true);
          return true;
        }
      }
      await clearSession();
      _refreshCompleter!.complete(false);
      return false;
    } catch (e) {
      debugPrint('[ApiClient] Refresh failed: $e');
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<String> presignAndUpload({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    String folder = 'uploads',
  }) async {
    final presign = await post(
      'storage/presign-upload',
      body: {
        'folder': folder,
        'file_name': fileName,
        'content_type': contentType,
      },
    );

    final uploadUrl = presign['upload_url']?.toString() ?? '';
    final publicUrl = presign['public_url']?.toString() ?? '';
    if (uploadUrl.isEmpty || publicUrl.isEmpty) {
      throw ApiException(500, 'آدرس آپلود از سرور دریافت نشد');
    }

    final rawHeaders = presign['headers'];
    final headers = <String, String>{'Content-Type': contentType};
    if (rawHeaders is Map) {
      rawHeaders.forEach((k, v) {
        headers[k.toString()] = v.toString();
      });
    }

    final uploadRes = await http
        .put(Uri.parse(uploadUrl), headers: headers, body: bytes)
        .timeout(const Duration(seconds: 60));

    if (uploadRes.statusCode < 200 || uploadRes.statusCode >= 300) {
      throw ApiException(
        uploadRes.statusCode,
        'خطا در آپلود فایل (${uploadRes.statusCode})',
      );
    }

    return publicUrl;
  }

  Future<void> deleteStorageObject(String objectKey) async {
    await delete('storage/object', body: {'object_key': objectKey});
  }
}

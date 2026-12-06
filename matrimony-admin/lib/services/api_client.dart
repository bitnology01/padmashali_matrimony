import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._internal();

  static final ApiClient instance = ApiClient._internal();

  static const _keyBaseUrl = 'api_base_url';
  static const _keyAccessToken = 'access_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _keyUsername = 'admin_username';
  static const _keyUserId = 'admin_user_id';

  String _baseUrl = _defaultBaseUrl();
  String? _accessToken;
  String? _refreshToken;
  String? _username;
  int? _userId;
  bool _initialized = false;

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _productionBaseUrl =
      'https://padmashali-matrimony-hs74.onrender.com';

  static String _defaultBaseUrl() {
    if (_envBaseUrl.trim().isNotEmpty) {
      return _envBaseUrl.trim();
    }
    return _productionBaseUrl;
  }

  String get baseUrl => _baseUrl;
  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  String? get username => _username;
  int? get userId => _userId;
  bool get hasSession =>
      _accessToken != null &&
      _accessToken!.isNotEmpty &&
      _refreshToken != null &&
      _refreshToken!.isNotEmpty;

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_keyBaseUrl);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      _baseUrl = _normalizeUrl(savedUrl);
    }
    _accessToken = prefs.getString(_keyAccessToken);
    _refreshToken = prefs.getString(_keyRefreshToken);
    _username = prefs.getString(_keyUsername);
    _userId = prefs.getInt(_keyUserId);
    _initialized = true;
  }

  String _normalizeUrl(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = trimmed.contains('onrender.com')
          ? 'https://$trimmed'
          : 'http://$trimmed';
    } else if (trimmed.startsWith('http://') &&
        trimmed.contains('onrender.com')) {
      trimmed = 'https://${trimmed.substring(7)}';
    }
    return trimmed;
  }

  Future<void> setBaseUrl(String url) async {
    await init();
    _baseUrl = _normalizeUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, _baseUrl);
  }

  Future<void> _saveTokens({
    required String accessToken,
    required String refreshToken,
    required String username,
    required int userId,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _username = username;
    _userId = userId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAccessToken, accessToken);
    await prefs.setString(_keyRefreshToken, refreshToken);
    await prefs.setString(_keyUsername, username);
    await prefs.setInt(_keyUserId, userId);
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _username = null;
    _userId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAccessToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.remove(_keyUsername);
    await prefs.remove(_keyUserId);
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');
    if (query == null || query.isEmpty) return uri;
    final cleanQuery = <String, String>{};
    query.forEach((k, v) {
      if (v != null && v.toString().isNotEmpty) {
        cleanQuery[k] = v.toString();
      }
    });
    return uri.replace(queryParameters: cleanQuery.isEmpty ? null : cleanQuery);
  }

  Map<String, String> _headers({bool jsonBody = true, bool withAuth = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (jsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    if (withAuth && _accessToken != null && _accessToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }
    return headers;
  }

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    await init();
    final data = await _sendJson(
      'POST',
      '/api/auth/login',
      body: {'username': username, 'password': password},
      withAuth: false,
      retryOn401: false,
    );
    final map = data as Map<String, dynamic>;
    final role = (map['role'] ?? '').toString().toUpperCase();
    if (role != 'ADMIN') {
      throw const ApiException(
        'Admin access required. This account is not an Admin.',
        statusCode: 403,
      );
    }
    await _saveTokens(
      accessToken: map['access_token'] as String,
      refreshToken: map['refresh_token'] as String,
      username: username,
      userId: (map['user_id'] as num).toInt(),
    );
    return map;
  }

  Future<bool> tryRefreshSession() async {
    await init();
    if (_refreshToken == null || _refreshToken!.isEmpty) return false;
    try {
      final resp = await http
          .post(
            _uri('/api/auth/refresh'),
            headers: _headers(withAuth: false),
            body: jsonEncode({'refresh_token': _refreshToken}),
          )
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        final role = (map['role'] ?? '').toString().toUpperCase();
        if (role != 'ADMIN') {
          await clearSession();
          return false;
        }
        await _saveTokens(
          accessToken: map['access_token'] as String,
          refreshToken: map['refresh_token'] as String,
          username: _username ?? 'admin',
          userId: (map['user_id'] as num).toInt(),
        );
        return true;
      }
      await clearSession();
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await post('/api/auth/change-password', body: {
      'current_password': currentPassword,
      'new_password': newPassword,
    });
  }

  Future<void> logout() async {
    try {
      if (_accessToken != null) {
        await post('/api/auth/logout');
      }
    } catch (_) {
      // Ignore network errors during logout
    } finally {
      await clearSession();
    }
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _sendJson('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, Map<String, dynamic>? query}) =>
      _sendJson('POST', path, body: body, query: query);

  Future<dynamic> put(String path, {Object? body, Map<String, dynamic>? query}) =>
      _sendJson('PUT', path, body: body, query: query);

  Future<dynamic> patch(String path, {Object? body, Map<String, dynamic>? query}) =>
      _sendJson('PATCH', path, body: body, query: query);

  Future<dynamic> delete(String path, {Map<String, dynamic>? query}) =>
      _sendJson('DELETE', path, query: query);

  Future<dynamic> _sendJson(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool withAuth = true,
    bool retryOn401 = true,
  }) async {
    await init();
    final uri = _uri(path, query);
    final encodedBody = body == null ? null : jsonEncode(body);

    http.Response resp;
    try {
      resp = await _dispatch(method, uri, encodedBody, withAuth: withAuth);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        'Cannot reach backend at $_baseUrl. Is the server running? ($e)',
      );
    }

    if (resp.statusCode == 401 && withAuth && retryOn401) {
      final refreshed = await tryRefreshSession();
      if (refreshed) {
        resp = await _dispatch(method, uri, encodedBody, withAuth: true);
      }
    }

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      if (resp.body.trim().isEmpty) return null;
      return jsonDecode(resp.body);
    }

    throw ApiException(_extractErrorMessage(resp), statusCode: resp.statusCode);
  }

  Future<http.Response> _dispatch(
    String method,
    Uri uri,
    String? encodedBody, {
    required bool withAuth,
  }) {
    final headers = _headers(jsonBody: encodedBody != null, withAuth: withAuth);
    const timeout = Duration(seconds: 20);
    switch (method) {
      case 'GET':
        return http.get(uri, headers: headers).timeout(timeout);
      case 'POST':
        return http.post(uri, headers: headers, body: encodedBody).timeout(timeout);
      case 'PUT':
        return http.put(uri, headers: headers, body: encodedBody).timeout(timeout);
      case 'PATCH':
        return http.patch(uri, headers: headers, body: encodedBody).timeout(timeout);
      case 'DELETE':
        return http.delete(uri, headers: headers).timeout(timeout);
      default:
        throw ApiException('Unsupported HTTP method: $method');
    }
  }

  Future<Map<String, dynamic>> uploadProfilePhoto({
    required int profileId,
    required Uint8List bytes,
    required String filename,
  }) =>
      _uploadImage(
        path: '/api/profiles/$profileId/images',
        bytes: bytes,
        filename: filename,
      );

  Future<Map<String, dynamic>> uploadKundliImage({
    required int profileId,
    required Uint8List bytes,
    required String filename,
  }) =>
      _uploadImage(
        path: '/api/profiles/$profileId/kundli',
        bytes: bytes,
        filename: filename,
      );

  Future<Map<String, dynamic>> uploadCompanySignature({
    required Uint8List bytes,
    required String filename,
  }) =>
      _uploadImage(
        path: '/api/admin/company-details/signature',
        bytes: bytes,
        filename: filename,
      );

  Future<Map<String, dynamic>> _uploadImage({
    required String path,
    required Uint8List bytes,
    required String filename,
  }) async {
    await init();
    final uri = _uri(path);
    final ext = filename.toLowerCase().split('.').last;
    final mediaType = ext == 'png'
        ? MediaType('image', 'png')
        : ext == 'webp'
            ? MediaType('image', 'webp')
            : MediaType('image', 'jpeg');

    Future<http.StreamedResponse> sendOnce() {
      final req = http.MultipartRequest('POST', uri);
      if (_accessToken != null) {
        req.headers['Authorization'] = 'Bearer $_accessToken';
      }
      req.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename,
          contentType: mediaType,
        ),
      );
      return req.send().timeout(const Duration(seconds: 30));
    }

    var streamed = await sendOnce();
    if (streamed.statusCode == 401) {
      final refreshed = await tryRefreshSession();
      if (refreshed) {
        streamed = await sendOnce();
      }
    }

    final resp = await http.Response.fromStream(streamed);
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    }
    throw ApiException(_extractErrorMessage(resp), statusCode: resp.statusCode);
  }

  Future<Uint8List> downloadReceiptPdf(int paymentOrReceiptId) async {
    await init();
    final uri = _uri('/api/payments/$paymentOrReceiptId/receipt');
    var resp = await http
        .get(uri, headers: _headers(jsonBody: false, withAuth: true))
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode == 401) {
      final refreshed = await tryRefreshSession();
      if (refreshed) {
        resp = await http
            .get(uri, headers: _headers(jsonBody: false, withAuth: true))
            .timeout(const Duration(seconds: 20));
      }
    }
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return resp.bodyBytes;
    }
    throw ApiException(_extractErrorMessage(resp), statusCode: resp.statusCode);
  }

  Future<Map<String, dynamic>> updatePaymentStatus(
      int paymentId, String paymentStatus) async {
    final res = await patch(
      '/api/admin/payments/$paymentId/status',
      body: {'payment_status': paymentStatus},
    );
    return (res as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> generateBill(int paymentId) async {
    final res = await post('/api/admin/payments/$paymentId/generate-bill');
    return (res as Map).cast<String, dynamic>();
  }

  Future<void> deletePayment(int paymentId) async {
    await delete('/api/admin/payments/$paymentId');
  }

  Future<Map<String, dynamic>> ocrBiodata(
      Uint8List bytes, String filename) async {
    final uri = Uri.parse('$baseUrl/api/admin/ocr-biodata');
    final request = http.MultipartRequest('POST', uri);
    if (_accessToken != null && _accessToken!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $_accessToken';
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
      ),
    );
    final streamed = await request.send().timeout(const Duration(seconds: 40));
    final resp = await http.Response.fromStream(streamed);
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return (jsonDecode(resp.body) as Map).cast<String, dynamic>();
    }
    throw ApiException(_extractErrorMessage(resp), statusCode: resp.statusCode);
  }

  String _extractErrorMessage(http.Response resp) {
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.isNotEmpty) return detail;
        if (detail is List && detail.isNotEmpty) {
          return detail.map((e) => e is Map ? (e['msg'] ?? e.toString()) : e.toString()).join('; ');
        }
        if (decoded['message'] is String) return decoded['message'] as String;
      }
    } catch (_) {
      // ignore JSON parse error
    }
    return 'Request failed (HTTP ${resp.statusCode})';
  }
}

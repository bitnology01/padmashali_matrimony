import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_role.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ClientApiClient {
  ClientApiClient._internal();

  static final ClientApiClient instance = ClientApiClient._internal();

  static const _keyBaseUrl = 'client_api_base_url';
  static const _keyAccessToken = 'client_access_token';
  static const _keyRefreshToken = 'client_refresh_token';
  static const _keyUsername = 'client_username';
  static const _keyRole = 'client_role';
  static const _keyUserId = 'client_user_id';

  static const _secureStorage = FlutterSecureStorage();

  String _baseUrl = _defaultBaseUrl();
  String? _accessToken;
  String? _refreshToken;
  String? _username;
  UserRole? _role;
  int? _userId;
  bool _requiresConsent = false;
  bool _initialized = false;
  void Function(String message)? onSessionExpired;

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _productionBaseUrl =
      'https://padmashali-matrimony-z85v.onrender.com';

  static String _defaultBaseUrl() {
    if (_envBaseUrl.trim().isNotEmpty) {
      return _envBaseUrl.trim();
    }
    return _productionBaseUrl;
  }

  String get baseUrl => _baseUrl;
  String? get username => _username;
  UserRole? get savedRole => _role;
  bool get hasSavedSession =>
      _refreshToken != null && _refreshToken!.isNotEmpty && _role != null;
  UserRole? get role => _role;
  int? get userId => _userId;
  bool get requiresConsent => _requiresConsent;

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_keyBaseUrl);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      _baseUrl = _normalizeUrl(savedUrl);
    }
    _accessToken = await _secureStorage.read(key: _keyAccessToken);
    _refreshToken = await _secureStorage.read(key: _keyRefreshToken);
    // Migrate legacy plaintext tokens from SharedPreferences if present.
    if (_accessToken == null) {
      final legacyAccess = prefs.getString(_keyAccessToken);
      if (legacyAccess != null) {
        _accessToken = legacyAccess;
        await _secureStorage.write(key: _keyAccessToken, value: legacyAccess);
        await prefs.remove(_keyAccessToken);
      }
    }
    if (_refreshToken == null) {
      final legacyRefresh = prefs.getString(_keyRefreshToken);
      if (legacyRefresh != null) {
        _refreshToken = legacyRefresh;
        await _secureStorage.write(key: _keyRefreshToken, value: legacyRefresh);
        await prefs.remove(_keyRefreshToken);
      }
    }
    _username = prefs.getString(_keyUsername);
    final roleStr = prefs.getString(_keyRole);
    if (roleStr == 'BRIDE') _role = UserRole.bride;
    if (roleStr == 'GROOM') _role = UserRole.groom;
    _userId = prefs.getInt(_keyUserId);
    _initialized = true;
  }

  bool _isLocalHost(String host) {
    final lower = host.toLowerCase();
    return lower.startsWith('localhost') ||
        lower.startsWith('127.0.0.1') ||
        lower.startsWith('10.0.2.2');
  }

  String _normalizeUrl(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = _isLocalHost(trimmed) ? 'http://$trimmed' : 'https://$trimmed';
    } else if (trimmed.startsWith('http://')) {
      final withoutScheme = trimmed.substring(7);
      if (!_isLocalHost(withoutScheme)) {
        trimmed = 'https://$withoutScheme';
      }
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
    required UserRole role,
    required int userId,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _username = username;
    _role = role;
    _userId = userId;
    await _secureStorage.write(key: _keyAccessToken, value: accessToken);
    await _secureStorage.write(key: _keyRefreshToken, value: refreshToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAccessToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.setString(_keyUsername, username);
    await prefs.setString(_keyRole, role == UserRole.bride ? 'BRIDE' : 'GROOM');
    await prefs.setInt(_keyUserId, userId);
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _username = null;
    _role = null;
    _userId = null;
    _requiresConsent = false;
    await _secureStorage.delete(key: _keyAccessToken);
    await _secureStorage.delete(key: _keyRefreshToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAccessToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.remove(_keyUsername);
    await prefs.remove(_keyRole);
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
    final headers = <String, String>{'Accept': 'application/json'};
    if (jsonBody) headers['Content-Type'] = 'application/json';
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
    final roleStr = (map['role'] ?? '').toString().toUpperCase();
    if (roleStr != 'BRIDE' && roleStr != 'GROOM') {
      throw const ApiException(
        'Please use a Bride or Groom account to sign in.',
        statusCode: 403,
      );
    }
    final role = roleStr == 'BRIDE' ? UserRole.bride : UserRole.groom;
    _requiresConsent = map['requires_consent'] == true;
    await _saveTokens(
      accessToken: map['access_token'] as String,
      refreshToken: map['refresh_token'] as String,
      username: username,
      role: role,
      userId: (map['user_id'] as num).toInt(),
    );
    return map;
  }

  Future<UserRole?> tryRefreshSession() async {
    await init();
    if (_refreshToken == null || _refreshToken!.isEmpty) return null;
    try {
      final resp = await http
          .post(
            _uri('/api/auth/refresh'),
            headers: _headers(withAuth: false),
            body: jsonEncode({'refresh_token': _refreshToken}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        final roleStr = (map['role'] ?? '').toString().toUpperCase();
        if (roleStr != 'BRIDE' && roleStr != 'GROOM') {
          await clearSession();
          return null;
        }
        final role = roleStr == 'BRIDE' ? UserRole.bride : UserRole.groom;
        _requiresConsent = map['requires_consent'] == true;
        await _saveTokens(
          accessToken: map['access_token'] as String,
          refreshToken: map['refresh_token'] as String,
          username: _username ?? '',
          role: role,
          userId: (map['user_id'] as num).toInt(),
        );
        return role;
      }
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        await clearSession();
        return null;
      }
      // Server 5xx / cold-start: keep saved session instead of forcing login
      return _role;
    } catch (_) {
      // Transient network error / timeout: keep saved session
      return _role;
    }
  }

  Future<void> acceptTerms() async {
    await post('/api/auth/accept-terms');
    _requiresConsent = false;
  }

  Future<Map<String, dynamic>> getPublicLegal() async {
    await init();
    final data = await _sendJson(
      'GET',
      '/api/public/legal',
      withAuth: false,
      retryOn401: false,
      notifyOn401: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  Future<void> logout() async {
    try {
      if (_accessToken != null) {
        await _sendJson(
          'POST',
          '/api/auth/logout',
          retryOn401: false,
          notifyOn401: false,
        );
      }
    } catch (_) {
    } finally {
      await clearSession();
    }
  }

  /// Checks with the server whether the current session is still active.
  /// If the server responds with 401 (e.g. admin force-logout),
  /// [onSessionExpired] is triggered automatically.
  Future<void> verifySession() async {
    await init();
    if (_accessToken == null || _accessToken!.isEmpty) return;
    try {
      await get('/api/auth/session');
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        try {
          await get('/api/profiles/me');
        } catch (_) {}
      }
    } catch (_) {
      // Ignore transient network errors during background session check.
    }
  }

  Future<void> _handleUnauthorizedResponse(String message) async {
    await clearSession();
    onSessionExpired?.call(
      message.isNotEmpty
          ? message
          : 'Your session has been logged out. Please login again.',
    );
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _sendJson('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, Map<String, dynamic>? query}) =>
      _sendJson('POST', path, body: body, query: query);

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
    bool notifyOn401 = true,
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
        'Cannot reach server at $_baseUrl. ($e)',
      );
    }

    if (resp.statusCode == 401 && withAuth && retryOn401) {
      final refreshed = await tryRefreshSession();
      if (refreshed != null) {
        resp = await _dispatch(method, uri, encodedBody, withAuth: true);
      }
    }

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      if (resp.body.trim().isEmpty) return null;
      return jsonDecode(resp.body);
    }
    final errMsg = _extractErrorMessage(resp);
    if (resp.statusCode == 401 && withAuth && notifyOn401) {
      await _handleUnauthorizedResponse(errMsg);
    }
    throw ApiException(errMsg, statusCode: resp.statusCode);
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
      case 'PATCH':
        return http.patch(uri, headers: headers, body: encodedBody).timeout(timeout);
      case 'DELETE':
        return http.delete(uri, headers: headers).timeout(timeout);
      default:
        throw ApiException('Unsupported method: $method');
    }
  }

  Future<Map<String, dynamic>> uploadProfilePhoto({
    required int profileId,
    required Uint8List bytes,
    required String filename,
  }) =>
      _sendProfilePhoto(
        method: 'POST',
        path: '/api/profiles/$profileId/images',
        bytes: bytes,
        filename: filename,
      );

  Future<Map<String, dynamic>> replaceProfilePhoto({
    required int profileId,
    required int imageId,
    required Uint8List bytes,
    required String filename,
  }) =>
      _sendProfilePhoto(
        method: 'PUT',
        path: '/api/profiles/$profileId/images/$imageId',
        bytes: bytes,
        filename: filename,
      );

  Future<Map<String, dynamic>> _sendProfilePhoto({
    required String method,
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
      final req = http.MultipartRequest(method, uri);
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
      if (refreshed != null) streamed = await sendOnce();
    }

    final resp = await http.Response.fromStream(streamed);
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    }
    final errMsg = _extractErrorMessage(resp);
    if (resp.statusCode == 401) {
      await _handleUnauthorizedResponse(errMsg);
    }
    throw ApiException(errMsg, statusCode: resp.statusCode);
  }

  Future<Uint8List> downloadReceiptPdf(int receiptId) async {
    await init();
    final uri = _uri('/api/payments/$receiptId/receipt');
    var resp = await http
        .get(uri, headers: _headers(jsonBody: false, withAuth: true))
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode == 401) {
      final refreshed = await tryRefreshSession();
      if (refreshed != null) {
        resp = await http
            .get(uri, headers: _headers(jsonBody: false, withAuth: true))
            .timeout(const Duration(seconds: 20));
      }
    }
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return resp.bodyBytes;
    }
    final errMsg = _extractErrorMessage(resp);
    if (resp.statusCode == 401) {
      await _handleUnauthorizedResponse(errMsg);
    }
    throw ApiException(errMsg, statusCode: resp.statusCode);
  }

  String _extractErrorMessage(http.Response resp) {
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.isNotEmpty) return detail;
        if (detail is List && detail.isNotEmpty) {
          return detail
              .map((e) => e is Map ? (e['msg'] ?? e.toString()) : e.toString())
              .join('; ');
        }
        if (decoded['message'] is String) return decoded['message'] as String;
      }
    } catch (_) {}
    return 'Request failed (HTTP ${resp.statusCode})';
  }
}

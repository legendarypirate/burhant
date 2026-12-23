import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import 'api_exception.dart';

/// Single entry point for every call to the Burkhant API.
///
/// Owns the session tokens, persists them, and transparently refreshes an
/// expired access token once before surfacing a 401 to the caller.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  static const _tokenKey = 'auth_token';
  static const _refreshKey = 'auth_refresh_token';
  static const _expiresAtKey = 'auth_expires_at';
  static const _savedPhoneKey = 'saved_phone';

  final http.Client _http = http.Client();

  String? _token;
  String? _refreshToken;
  DateTime? _expiresAt;

  /// Prevents a burst of parallel requests from all refreshing at once.
  Future<bool>? _refreshInFlight;

  String? get token => _token;
  bool get hasSession => _token != null && _refreshToken != null;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    _refreshToken = prefs.getString(_refreshKey);
    final expiry = prefs.getInt(_expiresAtKey);
    _expiresAt = expiry == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(expiry);
  }

  Future<void> saveSession(Map<String, dynamic> payload) async {
    _token = payload['token'] as String?;
    _refreshToken = payload['refreshToken'] as String?;
    final expiresIn = (payload['expiresIn'] as num?)?.toInt() ?? 3600;
    _expiresAt = DateTime.now().add(Duration(seconds: expiresIn));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, _token ?? '');
    await prefs.setString(_refreshKey, _refreshToken ?? '');
    await prefs.setInt(_expiresAtKey, _expiresAt!.millisecondsSinceEpoch);
  }

  Future<void> clearSession() async {
    _token = null;
    _refreshToken = null;
    _expiresAt = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_refreshKey);
    await prefs.remove(_expiresAtKey);
  }

  Future<String?> savedPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_savedPhoneKey);
  }

  Future<void> rememberPhone(String? phone) async {
    final prefs = await SharedPreferences.getInstance();
    if (phone == null || phone.isEmpty) {
      await prefs.remove(_savedPhoneKey);
    } else {
      await prefs.setString(_savedPhoneKey, phone);
    }
  }

  // ------------------------------------------------------------------ auth

  Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    final payload = await _send(
      'POST',
      '/api/auth/mobile/login',
      body: {'phone': phone, 'password': password},
      authenticated: false,
    );
    await saveSession(payload as Map<String, dynamic>);
    return payload;
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final payload = await _send(
      'POST',
      '/api/auth/change-password',
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
    // The server rotates the token version, so adopt the new session.
    await saveSession(payload as Map<String, dynamic>);
    return payload;
  }

  Future<Map<String, dynamic>> me() async =>
      await _send('GET', '/api/auth/me') as Map<String, dynamic>;

  Future<void> logout() async {
    try {
      await _send('POST', '/api/auth/logout');
    } on ApiException {
      // Signing out locally matters more than reaching the server.
    } finally {
      await clearSession();
    }
  }

  // -------------------------------------------------------------- requests

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Multipart upload used for the profile photo.
  Future<Map<String, dynamic>> uploadFile(
    String path, {
    required String filePath,
    String field = 'file',
  }) async {
    await _ensureFreshToken();

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${AppConfig.apiBaseUrl}$path'),
    )
      ..headers['Authorization'] = 'Bearer $_token'
      ..files.add(await http.MultipartFile.fromPath(field, filePath));

    try {
      final streamed = await request.send().timeout(
            const Duration(seconds: 60),
          );
      final response = await http.Response.fromStream(streamed);
      return _decode(response) as Map<String, dynamic>;
    } on SocketException {
      throw ApiException('Сүлжээнд холбогдож чадсангүй');
    } on TimeoutException {
      throw ApiException('Хүсэлт удаан хариу өглөө');
    }
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool authenticated = true,
    bool allowRetry = true,
  }) async {
    if (authenticated) await _ensureFreshToken();

    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path').replace(
      queryParameters: query?.isEmpty ?? true ? null : query,
    );

    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (authenticated && _token != null) 'Authorization': 'Bearer $_token',
    };

    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);

      final streamed = await _http.send(request).timeout(
            const Duration(seconds: 30),
          );
      response = await http.Response.fromStream(streamed);
    } on SocketException {
      throw ApiException('Сүлжээнд холбогдож чадсангүй');
    } on TimeoutException {
      throw ApiException('Хүсэлт удаан хариу өглөө');
    }

    // A rejected token may simply have expired between checks — refresh once.
    if (response.statusCode == 401 && authenticated && allowRetry) {
      if (await _refresh()) {
        return _send(
          method,
          path,
          body: body,
          query: query,
          authenticated: authenticated,
          allowRetry: false,
        );
      }
      await clearSession();
    }

    return _decode(response);
  }

  dynamic _decode(http.Response response) {
    if (response.statusCode == 204 || response.body.isEmpty) return null;

    dynamic payload;
    try {
      payload = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      payload = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return payload;
    }

    final message = payload is Map && payload['error'] is String
        ? payload['error'] as String
        : 'Алдаа гарлаа (${response.statusCode})';
    throw ApiException(message, statusCode: response.statusCode);
  }

  Future<void> _ensureFreshToken() async {
    if (_token == null || _expiresAt == null) return;
    if (DateTime.now().isBefore(_expiresAt!.subtract(AppConfig.refreshLeeway))) {
      return;
    }
    await _refresh();
  }

  Future<bool> _refresh() {
    return _refreshInFlight ??= _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
  }

  Future<bool> _performRefresh() async {
    if (_refreshToken == null) return false;

    try {
      final response = await _http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/api/auth/refresh'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refreshToken': _refreshToken}),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) return false;

      await saveSession(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

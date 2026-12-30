import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiService {
  static const String apiKey = 'bumpicare_flutter_2025_secure_key_xyz123abc456';

  static String? _workspaceType;
  static String? _workspaceInstituteId;
  static String? _authToken;

  // Global hooks wired by AdminAuthProvider for instant state transitions.
  static VoidCallback? onUnauthorized;
  static void Function(String message)? onMaintenance;
  static void Function(String reason, String message)? onAccessLocked;

  static void setAuthToken(String? token) {
    _authToken = (token != null && token.isNotEmpty) ? token : null;
  }

  static void setWorkspaceHeaders({
    required String type,
    String? instituteId,
  }) {
    _workspaceType = type;
    _workspaceInstituteId =
        (type == 'institute' && instituteId != null && instituteId.isNotEmpty)
            ? instituteId
            : null;
  }

  static void clearSession() {
    _authToken = null;
    _workspaceType = null;
    _workspaceInstituteId = null;
  }

  static Map<String, String> get workspaceHeaders {
    final map = <String, String>{};
    if (_workspaceType != null && _workspaceType!.isNotEmpty) {
      map['X-Workspace-Type'] = _workspaceType!;
    }
    if (_workspaceInstituteId != null && _workspaceInstituteId!.isNotEmpty) {
      map['X-Institute-Id'] = _workspaceInstituteId!;
    }
    return map;
  }

  static bool _shouldSkipWorkspaceHeaders(String endpoint) {
    const skippedPrefixes = [
      '/auth/me',
      '/auth/login',
      '/auth/logout',
      '/auth/verify-2fa-login',
      '/auth/forgot-password',
      '/settings/public',
    ];
    final clean = endpoint.split('?').first;
    return skippedPrefixes.any((prefix) => clean.startsWith(prefix));
  }

  static Map<String, String> buildHeaders({
    String? token,
    bool includeJsonContentType = true,
    bool includeWorkspaceHeaders = true,
  }) {
    final effectiveToken = (token != null && token.isNotEmpty) ? token : _authToken;
    final headers = <String, String>{
      'x-api-key': apiKey,
      'x-client-platform': 'mobile',
      if (includeWorkspaceHeaders) ...workspaceHeaders,
    };

    if (includeJsonContentType) {
      headers['Content-Type'] = 'application/json';
    }
    if (effectiveToken != null && effectiveToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $effectiveToken';
    }
    return headers;
  }

  static Map<String, String> _getHeaders({
    String? token,
    String endpoint = '',
  }) =>
      buildHeaders(
        token: token,
        includeWorkspaceHeaders: !_shouldSkipWorkspaceHeaders(endpoint),
      );

  static Future<Map<String, dynamic>> _call(
    Future<http.Response> Function() call, {
    String endpoint = '',
  }) async {
    try {
      final response = await call().timeout(const Duration(seconds: 30));
      return _handleResponse(response, endpoint: endpoint);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: 'Network error. Please check your internet connection.');
    }
  }

  static Future<Map<String, dynamic>> get(
    String endpoint, {
    String? token,
    Map<String, String>? queryParams,
  }) async {
    var url = '${ApiConfig.baseUrl}$endpoint';
    if (queryParams != null && queryParams.isNotEmpty) {
      final query = queryParams.entries
          .where((e) => e.value.isNotEmpty)
          .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
          .join('&');
      if (query.isNotEmpty) url = '$url?$query';
    }
    return _call(
      () => http.get(Uri.parse(url), headers: _getHeaders(token: token, endpoint: endpoint)),
      endpoint: endpoint,
    );
  }

  static Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    return _call(
      () => http.post(
        Uri.parse('${ApiConfig.baseUrl}$endpoint'),
        headers: _getHeaders(token: token, endpoint: endpoint),
        body: jsonEncode(body ?? {}),
      ),
      endpoint: endpoint,
    );
  }

  static Future<Map<String, dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    return _call(
      () => http.put(
        Uri.parse('${ApiConfig.baseUrl}$endpoint'),
        headers: _getHeaders(token: token, endpoint: endpoint),
        body: jsonEncode(body ?? {}),
      ),
      endpoint: endpoint,
    );
  }

  static Future<Map<String, dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    return _call(
      () => http.patch(
        Uri.parse('${ApiConfig.baseUrl}$endpoint'),
        headers: _getHeaders(token: token, endpoint: endpoint),
        body: jsonEncode(body ?? {}),
      ),
      endpoint: endpoint,
    );
  }

  static Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    return _call(
      () => http.delete(
        Uri.parse('${ApiConfig.baseUrl}$endpoint'),
        headers: _getHeaders(token: token, endpoint: endpoint),
        body: body != null ? jsonEncode(body) : null,
      ),
      endpoint: endpoint,
    );
  }

  /// Upload image to POST /upload/image and return the full normalized response.
  static Future<Map<String, dynamic>> uploadImage(File file) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/upload/image');
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(buildHeaders(includeJsonContentType: false));
      request.files.add(await http.MultipartFile.fromPath('image', file.path));

      final streamed = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);
      return _handleResponse(response, endpoint: '/upload/image');
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(message: 'Failed to upload image. Please try again.');
    }
  }

  static Map<String, dynamic> _handleResponse(
    http.Response response, {
    String endpoint = '',
  }) {
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        data = ApiConfig.normalizeMediaUrlsDeep(decoded) as Map<String, dynamic>;
      } else {
        data = {'success': response.statusCode >= 200 && response.statusCode < 300, 'data': decoded};
      }
    } catch (_) {
      throw ApiException(
        message: 'Unexpected server response (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    final message = (data['message'] ?? 'Something went wrong').toString();
    final code = data['code']?.toString();
    final isAuthEndpoint = endpoint.startsWith('/auth/login') ||
        endpoint.startsWith('/auth/verify-2fa-login') ||
        endpoint.startsWith('/auth/forgot-password');

    if (response.statusCode == 503 && data['isMaintenanceMode'] == true) {
      onMaintenance?.call(message);
    } else if (response.statusCode == 403 && data['userBlocked'] == true) {
      onAccessLocked?.call('blocked', message);
    } else if (response.statusCode == 403 && data['instituteSuspended'] == true) {
      onAccessLocked?.call('suspended', message);
    } else if (response.statusCode == 401 && !isAuthEndpoint) {
      onUnauthorized?.call();
    }

    throw ApiException(
      message: message,
      code: code,
      statusCode: response.statusCode,
      isMaintenanceMode: data['isMaintenanceMode'] == true,
      userBlocked: data['userBlocked'] == true,
      instituteSuspended: data['instituteSuspended'] == true,
      upgradeRequired: data['upgradeRequired'] == true,
      data: data,
    );
  }
}

class ApiException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;
  final bool isMaintenanceMode;
  final bool userBlocked;
  final bool instituteSuspended;
  final bool upgradeRequired;
  final dynamic data;

  ApiException({
    required this.message,
    this.code,
    this.statusCode,
    this.isMaintenanceMode = false,
    this.userBlocked = false,
    this.instituteSuspended = false,
    this.upgradeRequired = false,
    this.data,
  });

  @override
  String toString() => message;
}

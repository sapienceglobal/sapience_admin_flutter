import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/admin_dashboard_service.dart';

class AdminAuthProvider extends ChangeNotifier {
  static const _tokenKey = 'admin_jwt_token';
  static const _userKey = 'admin_user_json';
  static const _instituteKey = 'admin_institute_json';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  bool _initializing = true;
  bool _loading = false;
  String? _token;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _institute;
  String? _error;

  // 2FA challenge state
  bool _requires2FA = false;
  String? _pending2FAToken;

  // System lock states
  bool _isMaintenanceMode = false;
  bool _isAccountBlocked = false;
  bool _isInstituteSuspended = false;
  String _lockMessage = '';

  int _unreadNotifications = 0;

  AdminAuthProvider() {
    ApiService.onUnauthorized = _handleUnauthorized;
    ApiService.onMaintenance = (msg) => _setLockState(maintenance: true, message: msg);
    ApiService.onAccessLocked = (reason, msg) {
      if (reason == 'blocked') {
        _setLockState(blocked: true, message: msg);
      } else {
        _setLockState(suspended: true, message: msg);
      }
    };
  }

  bool get initializing => _initializing;
  bool get loading => _loading;
  bool get isAuthenticated => _token != null && _user != null && _user!['role'] == 'admin';
  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  Map<String, dynamic>? get institute => _institute;
  String? get error => _error;
  bool get requires2FA => _requires2FA;
  bool get isMaintenanceMode => _isMaintenanceMode;
  bool get isAccountBlocked => _isAccountBlocked;
  bool get isInstituteSuspended => _isInstituteSuspended;
  bool get isLocked => _isMaintenanceMode || _isAccountBlocked || _isInstituteSuspended;
  String get lockMessage => _lockMessage;
  int get unreadNotifications => _unreadNotifications;

  String? get instituteId {
    final raw = _user?['instituteId'] ?? _institute?['_id'];
    if (raw is Map) return raw['_id']?.toString();
    return raw?.toString();
  }

  String get instituteName => _institute?['name']?.toString() ?? 'My Institute';
  String get adminName => _user?['name']?.toString() ?? 'Admin';
  String get adminEmail => _user?['email']?.toString() ?? '';

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void cancel2FA() {
    _requires2FA = false;
    _pending2FAToken = null;
    _error = null;
    notifyListeners();
  }

  void _setLockState({
    bool maintenance = false,
    bool blocked = false,
    bool suspended = false,
    String message = '',
  }) {
    _isMaintenanceMode = maintenance;
    _isAccountBlocked = blocked;
    _isInstituteSuspended = suspended;
    _lockMessage = message;
    notifyListeners();
  }

  Future<void> _handleUnauthorized() async {
    if (_token == null) return;
    await logout(callApi: false);
  }

  String? _checkRoleRestriction(Map<String, dynamic> user) {
    final role = (user['role'] ?? '').toString().toLowerCase();
    if (role == 'admin') return null;
    if (role == 'student' || role == 'tutor') {
      return 'This app is exclusively for Institute Administrators. Students & Tutors, please sign in using the Sapience LMS app.';
    }
    if (role == 'superadmin') {
      return 'Superadmin console is available on the web portal (lms.sapienceglobal.com/superadmin).';
    }
    return 'Only Institute Administrator accounts can access Sapience LMS Admin.';
  }

  Future<void> restoreSession() async {
    _initializing = true;
    notifyListeners();

    try {
      final savedToken = await _secureStorage.read(key: _tokenKey);
      if (savedToken == null || savedToken.isEmpty) {
        _initializing = false;
        notifyListeners();
        return;
      }

      _token = savedToken;
      ApiService.setAuthToken(savedToken);

      final prefs = await SharedPreferences.getInstance();
      final cachedUser = prefs.getString(_userKey);
      final cachedInst = prefs.getString(_instituteKey);
      if (cachedUser != null) {
        _user = jsonDecode(cachedUser) as Map<String, dynamic>;
      }
      if (cachedInst != null) {
        _institute = jsonDecode(cachedInst) as Map<String, dynamic>;
      }
      if (instituteId != null && instituteId!.isNotEmpty) {
        ApiService.setWorkspaceHeaders(type: 'institute', instituteId: instituteId);
      }

      final meRes = await ApiService.get('/auth/me');
      final fetchedUser = meRes['user'] as Map<String, dynamic>?;
      if (fetchedUser == null) {
        await logout(callApi: false);
      } else {
        final roleError = _checkRoleRestriction(fetchedUser);
        if (roleError != null) {
          await logout(callApi: false);
          _error = roleError;
        } else {
          _user = fetchedUser;
          await _persistUser(fetchedUser);
          if (instituteId != null && instituteId!.isNotEmpty) {
            ApiService.setWorkspaceHeaders(type: 'institute', instituteId: instituteId);
          }
          await Future.wait([
            refreshInstitute(),
            refreshUnreadNotifications(),
          ]);
          _isMaintenanceMode = false;
          _isAccountBlocked = false;
          _isInstituteSuspended = false;
        }
      }
    } on ApiException catch (e) {
      if (e.isMaintenanceMode) {
        _setLockState(maintenance: true, message: e.message);
      } else if (e.userBlocked) {
        _setLockState(blocked: true, message: e.message);
      } else if (e.instituteSuspended) {
        _setLockState(suspended: true, message: e.message);
      } else if (e.statusCode == 401) {
        await logout(callApi: false);
      }
      // On transient network error, keep cached session so user can retry cleanly
    } catch (_) {
      // Keep cached session if offline
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await ApiService.post(
        '/auth/login',
        body: {'email': email.trim(), 'password': password},
      );

      if (res['requires2FA'] == true && res['tempToken'] != null) {
        _requires2FA = true;
        _pending2FAToken = res['tempToken'].toString();
        _loading = false;
        notifyListeners();
        return false;
      }

      return await _finalizeAuth(res);
    } on ApiException catch (e) {
      _error = e.message;
      if (e.isMaintenanceMode) {
        _setLockState(maintenance: true, message: e.message);
      }
      _loading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Unable to sign in. Please try again.';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> verify2FALogin(String code) async {
    if (_pending2FAToken == null) return false;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await ApiService.post(
        '/auth/verify-2fa-login',
        body: {'tempToken': _pending2FAToken, 'token': code.trim()},
      );
      return await _finalizeAuth(res);
    } on ApiException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Failed to verify 2FA code.';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> _finalizeAuth(Map<String, dynamic> res) async {
    final user = res['user'] as Map<String, dynamic>?;
    final token = res['token']?.toString();
    if (user == null || token == null || token.isEmpty) {
      _error = 'Invalid login response from server.';
      _loading = false;
      notifyListeners();
      return false;
    }

    final roleError = _checkRoleRestriction(user);
    if (roleError != null) {
      _error = roleError;
      _requires2FA = false;
      _pending2FAToken = null;
      _loading = false;
      notifyListeners();
      return false;
    }

    _token = token;
    _user = user;
    _requires2FA = false;
    _pending2FAToken = null;
    _isMaintenanceMode = false;
    _isAccountBlocked = false;
    _isInstituteSuspended = false;

    ApiService.setAuthToken(token);
    await _secureStorage.write(key: _tokenKey, value: token);
    await _persistUser(user);

    final instId = instituteId;
    if (instId != null && instId.isNotEmpty) {
      ApiService.setWorkspaceHeaders(type: 'institute', instituteId: instId);
    }

    await Future.wait([
      refreshInstitute(),
      refreshUnreadNotifications(),
    ]);

    _loading = false;
    notifyListeners();
    return true;
  }

  Future<void> refreshInstitute() async {
    if (_token == null) return;
    try {
      final res = await AdminDashboardService.getMyInstitute();
      if (res['institute'] is Map<String, dynamic>) {
        _institute = res['institute'] as Map<String, dynamic>;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_instituteKey, jsonEncode(_institute));
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> refreshUnreadNotifications() async {
    if (_token == null) return;
    try {
      final res = await AdminDashboardService.getNotifications(page: 1, limit: 1);
      final count = res['unreadCount'];
      if (count is int) {
        _unreadNotifications = count;
        notifyListeners();
      }
    } catch (_) {}
  }

  void updateLocalUser(Map<String, dynamic> updatedFields) {
    if (_user == null) return;
    _user = {..._user!, ...updatedFields};
    _persistUser(_user!);
    notifyListeners();
  }

  Future<void> clearLockAndRetry() async {
    _isMaintenanceMode = false;
    _isAccountBlocked = false;
    _isInstituteSuspended = false;
    _lockMessage = '';
    await restoreSession();
  }

  Future<void> _persistUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
  }

  Future<void> logout({bool callApi = true}) async {
    if (callApi && _token != null) {
      try {
        await ApiService.post('/auth/logout', body: {});
      } catch (_) {}
    }

    _token = null;
    _user = null;
    _institute = null;
    _requires2FA = false;
    _pending2FAToken = null;
    _isMaintenanceMode = false;
    _isAccountBlocked = false;
    _isInstituteSuspended = false;
    _lockMessage = '';
    _unreadNotifications = 0;

    ApiService.clearSession();
    await _secureStorage.delete(key: _tokenKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    await prefs.remove(_instituteKey);
    notifyListeners();
  }
}

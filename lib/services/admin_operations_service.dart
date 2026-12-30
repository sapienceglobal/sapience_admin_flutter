import 'api_service.dart';

class AdminOperationsService {
  // ── Courses ───────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getCourses() {
    return ApiService.get('/admin/courses');
  }

  static Future<Map<String, dynamic>> getCourseDetails(String id) {
    return ApiService.get('/admin/courses/$id');
  }

  static Future<Map<String, dynamic>> createCourse(Map<String, dynamic> body) {
    return ApiService.post('/admin/courses', body: body);
  }

  static Future<Map<String, dynamic>> updateCourse(String id, Map<String, dynamic> body) {
    return ApiService.put('/admin/courses/$id', body: body);
  }

  static Future<Map<String, dynamic>> updateCourseStatus(String id, String status) {
    return ApiService.put('/admin/courses/$id/status', body: {'status': status});
  }

  static Future<Map<String, dynamic>> deleteCourse(String id) {
    return ApiService.delete('/admin/courses/$id');
  }

  // ── Batches ───────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getBatches() {
    return ApiService.get('/batches');
  }

  static Future<Map<String, dynamic>> getBatchDetails(String id) {
    return ApiService.get('/batches/$id');
  }

  static Future<Map<String, dynamic>> createBatch(Map<String, dynamic> body) {
    return ApiService.post('/batches', body: body);
  }

  static Future<Map<String, dynamic>> updateBatch(String id, Map<String, dynamic> body) {
    return ApiService.put('/batches/$id', body: body);
  }

  static Future<Map<String, dynamic>> deleteBatch(String id) {
    return ApiService.delete('/batches/$id');
  }

  static Future<Map<String, dynamic>> addBatchAnnouncement(String id, String message) {
    return ApiService.post(
      '/batches/$id/announcements',
      body: {'text': message, 'message': message, 'title': 'Announcement'},
    );
  }

  // ── Categories ────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getCategories() {
    return ApiService.get('/categories');
  }

  static Future<Map<String, dynamic>> createCategory(Map<String, dynamic> body) {
    return ApiService.post('/categories', body: body);
  }

  static Future<Map<String, dynamic>> updateCategory(String id, Map<String, dynamic> body) {
    return ApiService.patch('/categories/$id', body: body);
  }

  static Future<Map<String, dynamic>> deleteCategory(String id) {
    return ApiService.delete('/categories/$id');
  }

  // ── Branches / Facilities ─────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getFacilities() {
    return ApiService.get('/facilities');
  }

  static Future<Map<String, dynamic>> createFacility(Map<String, dynamic> body) {
    return ApiService.post('/facilities', body: body);
  }

  static Future<Map<String, dynamic>> updateFacility(String id, Map<String, dynamic> body) {
    return ApiService.put('/facilities/$id', body: body);
  }

  static Future<Map<String, dynamic>> deleteFacility(String id) {
    return ApiService.delete('/facilities/$id');
  }

  // ── Fees ──────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getFees() {
    return ApiService.get('/admin/fees');
  }

  static Future<Map<String, dynamic>> issueFee(Map<String, dynamic> body) {
    return ApiService.post('/admin/fees/issue', body: body);
  }

  static Future<Map<String, dynamic>> updateFeeStatus(String id, String status) {
    return ApiService.put('/admin/fees/$id/status', body: {'status': status});
  }

  static Future<Map<String, dynamic>> deleteFee(String id) {
    return ApiService.delete('/admin/fees/$id');
  }

  // ── Earnings & Payouts ────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getEarnings() {
    return ApiService.get('/admin/earnings');
  }

  static Future<Map<String, dynamic>> getPayouts({String? status, String? search}) async {
    final params = <String, String>{
      if (status != null && status.isNotEmpty && status != 'all') 'status': status,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    try {
      return await ApiService.get('/admin/payouts', queryParams: params);
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return ApiService.get('/admin/payout-requests', queryParams: params);
      }
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> updatePayoutStatus(String id, Map<String, dynamic> body) {
    return ApiService.put('/admin/payouts/$id', body: body);
  }

  // ── System, Logs, Zoom, Subscription & Security ───────────────────────────
  static Future<Map<String, dynamic>> getSubscriptionPlans() {
    return ApiService.get('/subscriptions', queryParams: {'planType': 'institute'});
  }

  static Future<Map<String, dynamic>> getSystemLogs({int page = 1, int limit = 25}) {
    return ApiService.get(
      '/admin/logs',
      queryParams: {'page': '$page', 'limit': '$limit'},
    );
  }

  static Future<Map<String, dynamic>> getZoomConfig() {
    return ApiService.get('/zoom-config');
  }

  static Future<Map<String, dynamic>> updateZoomConfig(Map<String, dynamic> body) {
    return ApiService.put('/zoom-config', body: body);
  }

  static Future<Map<String, dynamic>> getActiveSessions() {
    return ApiService.get('/auth/sessions');
  }

  static Future<Map<String, dynamic>> revokeSession(String sessionId) {
    return ApiService.delete('/auth/sessions/$sessionId');
  }

  // ── Profile & 2FA ─────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) {
    return ApiService.patch('/auth/profile', body: body);
  }

  static Future<Map<String, dynamic>> updateProfileImage(String imageUrl, {String? cloudinaryId}) {
    return ApiService.patch('/auth/profile-image', body: {
      'profileImage': imageUrl,
      if (cloudinaryId != null) 'cloudinaryId': cloudinaryId,
    });
  }

  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return ApiService.post('/auth/change-password', body: {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
  }

  static Future<Map<String, dynamic>> enable2FA() {
    return ApiService.post('/auth/enable-2fa', body: {});
  }

  static Future<Map<String, dynamic>> verify2FA(String code) {
    return ApiService.post('/auth/verify-2fa', body: {'token': code});
  }

  static Future<Map<String, dynamic>> disable2FA({String? password, String? code}) {
    return ApiService.post('/auth/disable-2fa', body: {
      if (password != null && password.isNotEmpty) 'password': password,
      if (code != null && code.isNotEmpty) 'token': code,
    });
  }

  static Future<Map<String, dynamic>> deleteAccount(String password) {
    return ApiService.delete('/auth/account', body: {'password': password});
  }
}

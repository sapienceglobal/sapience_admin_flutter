import 'api_service.dart';

class AdminDashboardService {
  static Future<Map<String, dynamic>> getStats() {
    return ApiService.get('/admin/stats');
  }

  static Future<Map<String, dynamic>> getDetailedStats() {
    return ApiService.get('/admin/stats/detailed');
  }

  static Future<Map<String, dynamic>> getMyInstitute() {
    return ApiService.get('/user-institute/me');
  }

  static Future<Map<String, dynamic>> updateMyInstitute(Map<String, dynamic> body) {
    return ApiService.put('/user-institute/me', body: body);
  }

  static Future<Map<String, dynamic>> getAdminSettings() {
    return ApiService.get('/admin/settings');
  }

  static Future<Map<String, dynamic>> getGlobalTheme() {
    return ApiService.get('/settings/global-theme');
  }

  static Future<Map<String, dynamic>> getPublicSettings() {
    return ApiService.get('/settings/public');
  }

  static Future<Map<String, dynamic>> getNotifications({int page = 1, int limit = 30}) {
    return ApiService.get(
      '/notifications',
      queryParams: {'page': '$page', 'limit': '$limit'},
    );
  }

  static Future<Map<String, dynamic>> markNotificationRead(String id) {
    return ApiService.put('/notifications/$id/read', body: {});
  }

  static Future<Map<String, dynamic>> markAllNotificationsRead() {
    return ApiService.put('/notifications/read-all', body: {});
  }
}

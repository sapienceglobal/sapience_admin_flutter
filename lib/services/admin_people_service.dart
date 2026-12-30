import 'api_service.dart';

class AdminPeopleService {
  // ── Students ──────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getStudents() {
    return ApiService.get('/admin/students');
  }

  static Future<Map<String, dynamic>> getStudentDetails(String userId) {
    return ApiService.get('/admin/students/$userId');
  }

  // ── Tutors ────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getTutors() {
    return ApiService.get('/admin/tutors');
  }

  static Future<Map<String, dynamic>> getTutorDetails(String userId) {
    return ApiService.get('/admin/tutors/$userId');
  }

  /// IMPORTANT: [tutorProfileId] must be `tutor['tutorId']` (Tutor._id), NOT `user._id`.
  static Future<Map<String, dynamic>> verifyTutor(String tutorProfileId, bool isVerified) {
    return ApiService.put(
      '/admin/tutors/$tutorProfileId/verify',
      body: {'isVerified': isVerified},
    );
  }

  // ── Direct User CRUD ──────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> createUser(Map<String, dynamic> body) {
    return ApiService.post('/admin/users', body: body);
  }

  static Future<Map<String, dynamic>> updateUser(String userId, Map<String, dynamic> body) {
    return ApiService.put('/admin/users/$userId', body: body);
  }

  static Future<Map<String, dynamic>> setUserBlocked(String userId, bool isBlocked) {
    return ApiService.put(
      '/admin/users/$userId/status',
      body: {'isBlocked': isBlocked},
    );
  }

  static Future<Map<String, dynamic>> removeUserFromInstitute(String userId) {
    return ApiService.delete('/admin/users/$userId/remove-from-institute');
  }

  static Future<Map<String, dynamic>> deleteUser(String userId) {
    return ApiService.delete('/admin/users/$userId');
  }

  // ── Membership Join Requests & Direct Link Existing Member ────────────────
  static Future<Map<String, dynamic>> getPendingRequests(String role) {
    return ApiService.get(
      '/membership/requests',
      queryParams: {'status': 'pending', 'role': role},
    );
  }

  static Future<Map<String, dynamic>> approveRequest(String membershipId) {
    return ApiService.put('/membership/$membershipId/approve', body: {});
  }

  static Future<Map<String, dynamic>> rejectRequest(
    String membershipId, {
    String reason = 'Declined by institute admin',
  }) {
    return ApiService.put(
      '/membership/$membershipId/reject',
      body: {'reason': reason},
    );
  }

  static Future<Map<String, dynamic>> addExistingMember(String email, String role) {
    return ApiService.post(
      '/membership/add-member',
      body: {'email': email.trim(), 'role': role},
    );
  }

  // ── Invites ───────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getInvites({int page = 1, int limit = 50, String? status}) {
    return ApiService.get(
      '/admin/invites',
      queryParams: {
        'page': '$page',
        'limit': '$limit',
        if (status != null && status.isNotEmpty && status != 'all') 'status': status,
      },
    );
  }

  static Future<Map<String, dynamic>> sendBulkInvites(
    List<Map<String, dynamic>> invites, {
    String type = 'form',
  }) {
    return ApiService.post(
      '/admin/invites/bulk',
      body: {'invites': invites, 'type': type},
    );
  }

  static Future<Map<String, dynamic>> resendInvite(String inviteId) {
    return ApiService.post('/admin/invites/$inviteId/resend', body: {});
  }

  static Future<Map<String, dynamic>> revokeInvite(String inviteId) {
    return ApiService.delete('/admin/invites/$inviteId');
  }

  // ── Leave Requests ────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getLeaves({String? status, String? role}) {
    return ApiService.get(
      '/leaves',
      queryParams: {
        if (status != null && status.isNotEmpty && status != 'all') 'status': status,
        if (role != null && role.isNotEmpty && role != 'all') 'role': role,
      },
    );
  }

  static Future<Map<String, dynamic>> updateLeaveStatus(
    String leaveId,
    String status, {
    String? adminComment,
  }) {
    return ApiService.put(
      '/leaves/$leaveId/status',
      body: {
        'status': status,
        if (adminComment != null && adminComment.trim().isNotEmpty)
          'adminComment': adminComment.trim(),
      },
    );
  }
}

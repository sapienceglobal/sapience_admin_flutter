import 'package:flutter/material.dart';
import '../../services/admin_people_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class TutorDetailScreen extends StatefulWidget {
  final String userId;
  const TutorDetailScreen({super.key, required this.userId});

  @override
  State<TutorDetailScreen> createState() => _TutorDetailScreenState();
}

class _TutorDetailScreenState extends State<TutorDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _tutor;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _courses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await AdminPeopleService.getTutorDetails(widget.userId);
      if (!mounted) return;
      setState(() {
        _tutor = (res['tutor'] as Map?)?.cast<String, dynamic>();
        _stats = (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        _courses = ((res['courses'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _toggleVerify() async {
    final tutorProfileId = _tutor?['tutorId']?.toString();
    if (tutorProfileId == null || tutorProfileId.isEmpty) {
      showAdminSnack(context, 'Tutor profile ID missing.', isError: true);
      return;
    }
    try {
      final next = _tutor?['isVerified'] != true;
      await AdminPeopleService.verifyTutor(tutorProfileId, next);
      if (!mounted) return;
      showAdminSnack(context, next ? 'Tutor verified.' : 'Tutor unverified.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = _tutor;

    return Scaffold(
      appBar: AppBar(title: const Text('Tutor Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || t == null
              ? ErrorRetryWidget(message: _error ?? 'Tutor not found', onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      SapienceCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            AdminAvatar(
                              name: t['name']?.toString() ?? 'T',
                              imageUrl: t['profileImage']?.toString(),
                              radius: 34,
                              color: const Color(0xFF0E7C4A),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              t['name']?.toString() ?? 'Tutor',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(t['email']?.toString() ?? '', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AdminStatusPill(status: t['isVerified'] == true ? 'verified' : 'unverified'),
                                const SizedBox(width: 10),
                                TextButton.icon(
                                  onPressed: _toggleVerify,
                                  icon: Icon(
                                    t['isVerified'] == true ? Icons.unpublished_outlined : Icons.verified_rounded,
                                    size: 16,
                                  ),
                                  label: Text(t['isVerified'] == true ? 'Unverify' : 'Verify Now'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: AdminKpiCard(
                                    icon: Icons.layers_rounded,
                                    label: 'Courses',
                                    value: '${_stats['totalCourses'] ?? _courses.length}',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: AdminKpiCard(
                                    icon: Icons.groups_rounded,
                                    label: 'Students',
                                    value: '${_stats['totalStudents'] ?? 0}',
                                    accentColor: const Color(0xFF0E7C4A),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            AdminKpiCard(
                              icon: Icons.currency_rupee_rounded,
                              label: 'Total Course Revenue',
                              value: formatInr(_stats['totalEarnings'] as num?),
                              accentColor: const Color(0xFFD97706),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Courses (${_courses.length})',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_courses.isEmpty)
                        const SapienceCard(
                          padding: EdgeInsets.all(20),
                          child: Center(child: Text('No courses created yet.', style: TextStyle(color: Colors.grey))),
                        )
                      else
                        for (final c in _courses) ...[
                          SapienceCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c['title']?.toString() ?? 'Course', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 4),
                                      Text(formatInr(c['price'] as num?), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                AdminStatusPill(status: c['status']?.toString() ?? 'draft'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                    ],
                  ),
                ),
    );
  }
}

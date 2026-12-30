import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class CourseDetailScreen extends StatefulWidget {
  final String courseId;
  const CourseDetailScreen({super.key, required this.courseId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _course;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _students = [];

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
      final res = await AdminOperationsService.getCourseDetails(widget.courseId);
      if (!mounted) return;
      setState(() {
        _course = (res['course'] as Map?)?.cast<String, dynamic>();
        _stats = (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        _students = ((res['students'] as List?) ?? [])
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

  @override
  Widget build(BuildContext context) {
    final c = _course;
    return Scaffold(
      appBar: AppBar(title: const Text('Course Details')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || c == null
              ? ErrorRetryWidget(message: _error ?? 'Course not found', onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      SapienceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c['title']?.toString() ?? 'Course',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                AdminStatusPill(status: c['status']?.toString() ?? 'draft'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(c['description']?.toString() ?? '', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: AdminKpiCard(
                                    icon: Icons.groups_rounded,
                                    label: 'Enrolled',
                                    value: '${_stats['totalStudents'] ?? _students.length}',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: AdminKpiCard(
                                    icon: Icons.payments_rounded,
                                    label: 'Revenue',
                                    value: formatInr(_stats['totalRevenue'] as num?),
                                    accentColor: const Color(0xFF0E7C4A),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Enrolled Students (${_students.length})',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      if (_students.isEmpty)
                        const SapienceCard(
                          padding: EdgeInsets.all(18),
                          child: Center(child: Text('No students enrolled yet.', style: TextStyle(color: Colors.grey))),
                        )
                      else
                        for (final s in _students) ...[
                          SapienceCard(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    AdminAvatar(name: s['name']?.toString() ?? 'S', radius: 18),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(s['name']?.toString() ?? 'Student', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                                          Text(s['email']?.toString() ?? '', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${s['progress'] ?? 0}%',
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SapienceProgressBar(
                                  value: (((s['progress'] as num?)?.toDouble() ?? 0).clamp(0, 100)) / 100.0,
                                ),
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

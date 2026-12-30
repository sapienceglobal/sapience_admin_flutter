import 'package:flutter/material.dart';
import '../../services/admin_people_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class StudentDetailScreen extends StatefulWidget {
  final String userId;
  const StudentDetailScreen({super.key, required this.userId});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _student;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _enrollments = [];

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
      final res = await AdminPeopleService.getStudentDetails(widget.userId);
      if (!mounted) return;
      setState(() {
        _student = (res['student'] as Map?)?.cast<String, dynamic>();
        _stats = (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        _enrollments = ((res['enrollments'] as List?) ?? [])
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = _student;

    return Scaffold(
      appBar: AppBar(title: const Text('Student Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || s == null
              ? ErrorRetryWidget(message: _error ?? 'Student not found', onRetry: _load)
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
                              name: s['name']?.toString() ?? 'S',
                              imageUrl: s['profileImage']?.toString(),
                              radius: 34,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s['name']?.toString() ?? 'Student',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(s['email']?.toString() ?? '', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                            if ((s['phone']?.toString() ?? '').isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(s['phone'].toString(), style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
                            ],
                            const SizedBox(height: 10),
                            AdminStatusPill(status: s['isBlocked'] == true ? 'blocked' : 'active'),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: AdminKpiCard(
                                    icon: Icons.menu_book_rounded,
                                    label: 'Enrolled Courses',
                                    value: '${_stats['totalEnrolled'] ?? _enrollments.length}',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: AdminKpiCard(
                                    icon: Icons.payments_rounded,
                                    label: 'Total Spent',
                                    value: formatInr(_stats['totalSpent'] as num?),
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
                        'Enrolled Courses (${_enrollments.length})',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_enrollments.isEmpty)
                        const SapienceCard(
                          padding: EdgeInsets.all(20),
                          child: Center(child: Text('No enrollments yet.', style: TextStyle(color: Colors.grey))),
                        )
                      else
                        for (final e in _enrollments) ...[
                          Builder(
                            builder: (_) {
                              final course = (e['courseId'] as Map?)?.cast<String, dynamic>() ?? {};
                              final prog = ((e['progress'] as Map?)?['percentage'] as num?)?.toDouble() ?? 0;
                              return SapienceCard(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            course['title']?.toString() ?? 'Course',
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                        Text(
                                          formatInr(course['price'] as num?),
                                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Enrolled ${formatDateShort(e['createdAt'])} · ${prog.round()}% complete',
                                      style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                                    ),
                                    const SizedBox(height: 8),
                                    SapienceProgressBar(value: (prog.clamp(0, 100)) / 100.0),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }
}

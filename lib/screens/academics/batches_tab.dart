import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../services/admin_people_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';
import 'batch_detail_screen.dart';

class BatchesTab extends StatefulWidget {
  const BatchesTab({super.key});

  @override
  State<BatchesTab> createState() => _BatchesTabState();
}

class _BatchesTabState extends State<BatchesTab> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _batches = [];
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _tutors = [];
  List<Map<String, dynamic>> _students = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      if (_batches.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        AdminOperationsService.getBatches(),
        AdminOperationsService.getCourses().catchError((_) => <String, dynamic>{}),
        AdminPeopleService.getTutors().catchError((_) => <String, dynamic>{}),
        AdminPeopleService.getStudents().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      setState(() {
        _batches = ((results[0]['batches'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _courses = ((results[1]['courses'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _tutors = ((results[2]['tutors'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _students = ((results[3]['students'] as List?) ?? [])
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

  void _openBatchSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final gradeCtrl = TextEditingController(text: existing?['grade']?.toString() ?? '');
    final schedCtrl = TextEditingController(text: existing?['scheduleDescription']?.toString() ?? '');

    final validTutors = _tutors.where((t) => t['tutorId'] != null).toList();
    String? courseId = existing?['courseId'] is Map
        ? existing!['courseId']['_id']?.toString()
        : existing?['courseId']?.toString();
    courseId ??= _courses.isNotEmpty ? _courses.first['_id'].toString() : null;

    String? tutorProfileId = existing?['tutorId'] is Map
        ? existing!['tutorId']['_id']?.toString()
        : existing?['tutorId']?.toString();
    tutorProfileId ??= validTutors.isNotEmpty ? validTutors.first['tutorId'].toString() : null;

    DateTime startDate = DateTime.tryParse(existing?['startDate']?.toString() ?? '') ?? DateTime.now();
    DateTime? endDate = DateTime.tryParse(existing?['endDate']?.toString() ?? '');

    final selectedStudentIds = <String>{
      ...((existing?['students'] as List?) ?? []).map((e) => e is Map ? e['_id'].toString() : e.toString()),
    };

    bool saving = false;

    showAdminSheet(
      context,
      title: isEdit ? 'Edit Batch' : 'Create Batch',
      subtitle: 'Link a course, assign faculty, schedule & enroll students.',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Batch Name *')),
              const SizedBox(height: 12),
              if (_courses.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: _courses.any((c) => c['_id'].toString() == courseId) ? courseId : null,
                  decoration: const InputDecoration(labelText: 'Course *'),
                  items: _courses
                      .map((c) => DropdownMenuItem(
                            value: c['_id'].toString(),
                            child: Text(c['title']?.toString() ?? 'Course'),
                          ))
                      .toList(),
                  onChanged: (v) => setSheetState(() => courseId = v),
                ),
                const SizedBox(height: 12),
              ],
              if (validTutors.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: validTutors.any((t) => t['tutorId'].toString() == tutorProfileId) ? tutorProfileId : null,
                  decoration: const InputDecoration(labelText: 'Primary Tutor *'),
                  items: validTutors
                      .map((t) => DropdownMenuItem(
                            value: t['tutorId'].toString(),
                            child: Text(t['name']?.toString() ?? 'Tutor'),
                          ))
                      .toList(),
                  onChanged: (v) => setSheetState(() => tutorProfileId = v),
                ),
                const SizedBox(height: 12),
              ],
              TextField(controller: gradeCtrl, decoration: const InputDecoration(labelText: 'Grade / Track (Optional)')),
              const SizedBox(height: 12),
              TextField(
                controller: schedCtrl,
                decoration: const InputDecoration(labelText: 'Schedule (e.g. Mon-Fri 6 PM)'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: Text('Start: ${formatDateShort(startDate)}', style: const TextStyle(fontSize: 12)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: startDate,
                          firstDate: DateTime(2023),
                          lastDate: DateTime(2032),
                        );
                        if (picked != null) setSheetState(() => startDate = picked);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.event_rounded, size: 16),
                      label: Text(
                        endDate != null ? 'End: ${formatDateShort(endDate)}' : 'End Date',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: endDate ?? startDate.add(const Duration(days: 90)),
                          firstDate: startDate,
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setSheetState(() => endDate = picked);
                      },
                    ),
                  ),
                ],
              ),
              if (_students.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Enroll Students (${selectedStudentIds.length} selected)',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Container(
                  constraints: const BoxConstraints(maxHeight: 180),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _students.length,
                    itemBuilder: (_, i) {
                      final st = _students[i];
                      final sid = st['_id'].toString();
                      final checked = selectedStudentIds.contains(sid);
                      return CheckboxListTile(
                        dense: true,
                        value: checked,
                        title: Text(st['name']?.toString() ?? 'Student', style: const TextStyle(fontSize: 13)),
                        subtitle: Text(st['email']?.toString() ?? '', style: const TextStyle(fontSize: 11)),
                        onChanged: (v) {
                          setSheetState(() {
                            if (v == true) {
                              selectedStudentIds.add(sid);
                            } else {
                              selectedStudentIds.remove(sid);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (nameCtrl.text.trim().isEmpty || courseId == null) {
                          showAdminSnack(ctx, 'Batch name and course are required.', isError: true);
                          return;
                        }
                        if (!isEdit && tutorProfileId == null) {
                          showAdminSnack(ctx, 'Please add a tutor before creating a batch.', isError: true);
                          return;
                        }
                        setSheetState(() => saving = true);
                        try {
                          final payload = <String, dynamic>{
                            'name': nameCtrl.text.trim(),
                            'courseId': courseId,
                            if (tutorProfileId != null) 'tutorId': tutorProfileId,
                            'grade': gradeCtrl.text.trim(),
                            'scheduleDescription': schedCtrl.text.trim(),
                            'startDate': startDate.toIso8601String(),
                            if (endDate != null) 'endDate': endDate!.toIso8601String(),
                            'students': selectedStudentIds.toList(),
                          };
                          if (isEdit) {
                            await AdminOperationsService.updateBatch(existing['_id'].toString(), payload);
                          } else {
                            await AdminOperationsService.createBatch(payload);
                          }
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          showAdminSnack(context, isEdit ? 'Batch updated.' : 'Batch created.');
                          _load();
                        } catch (e) {
                          setSheetState(() => saving = false);
                          if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                        }
                      },
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                child: saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(isEdit ? 'Save Changes' : 'Create Batch'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteBatch(Map<String, dynamic> b) async {
    final ok = await showAdminConfirmDialog(
      context,
      title: 'Delete Batch',
      message: 'Delete "${b['name']}"?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await AdminOperationsService.deleteBatch(b['_id'].toString());
      if (mounted) showAdminSnack(context, 'Batch deleted.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final items = q.isEmpty
        ? _batches
        : _batches.where((b) => (b['name'] ?? '').toString().toLowerCase().contains(q)).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_batches',
        onPressed: () => _openBatchSheet(),
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Batch', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryWidget(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                    children: [
                      AdminSearchFilterBar(
                        controller: _searchCtrl,
                        hintText: 'Search batches...',
                        onChanged: (_) => setState(() {}),
                        onFilterSelected: (_) {},
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        EmptyStateWidget(
                          icon: Icons.view_timeline_outlined,
                          title: 'No Batches Yet',
                          subtitle: 'Group students & faculty into scheduled batches.',
                          actionText: 'Create Batch',
                          onAction: () => _openBatchSheet(),
                        )
                      else
                        for (final b in items) ...[
                          SapienceCard(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => BatchDetailScreen(batchId: b['_id'].toString()),
                              ),
                            ),
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: const Color(0xFF7C3AED).withValues(alpha: 0.14),
                                  child: const Icon(Icons.view_timeline_rounded, color: Color(0xFF7C3AED)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(b['name']?.toString() ?? 'Batch', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                                      Text(
                                        '${(b['students'] as List?)?.length ?? 0} students · Starts ${formatDateShort(b['startDate'])}',
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                      ),
                                      const SizedBox(height: 4),
                                      AdminStatusPill(status: b['status']?.toString() ?? 'active'),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (a) {
                                    if (a == 'edit') _openBatchSheet(existing: b);
                                    if (a == 'delete') _deleteBatch(b);
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.error))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }
}

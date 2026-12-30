import 'package:flutter/material.dart';
import '../../services/admin_people_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';
import 'student_detail_screen.dart';

class StudentsTab extends StatefulWidget {
  const StudentsTab({super.key});

  @override
  State<StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<StudentsTab> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _requests = [];
  Map<String, dynamic> _stats = {};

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
      if (_students.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        AdminPeopleService.getStudents(),
        AdminPeopleService.getPendingRequests('student').catchError((_) => <String, dynamic>{}),
      ]);
      final sRes = results[0];
      final rRes = results[1];
      if (!mounted) return;
      setState(() {
        _students = ((sRes['students'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _stats = (sRes['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        _requests = ((rRes['requests'] ?? rRes['data']) as List? ?? [])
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

  List<Map<String, dynamic>> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _students.where((s) {
      if (_filter == 'active' && s['isBlocked'] == true) return false;
      if (_filter == 'blocked' && s['isBlocked'] != true) return false;
      if (q.isEmpty) return true;
      final name = (s['name'] ?? '').toString().toLowerCase();
      final email = (s['email'] ?? '').toString().toLowerCase();
      final phone = (s['phone'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q) || phone.contains(q);
    }).toList();
  }

  void _openAddStudentSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: existing?['email']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: existing?['phone']?.toString() ?? '');
    final passCtrl = TextEditingController();
    final existingEmailCtrl = TextEditingController();
    bool linkExistingMode = false;
    bool saving = false;

    showAdminSheet(
      context,
      title: isEdit ? 'Edit Student' : 'Add Student',
      subtitle: isEdit
          ? 'Update student profile information.'
          : 'Create a new account (credentials emailed automatically) or link an existing user.',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isEdit) ...[
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Create New'), icon: Icon(Icons.person_add_outlined, size: 16)),
                    ButtonSegment(value: true, label: Text('Link Existing'), icon: Icon(Icons.link_rounded, size: 16)),
                  ],
                  selected: {linkExistingMode},
                  onSelectionChanged: (s) => setSheetState(() => linkExistingMode = s.first),
                ),
                const SizedBox(height: 16),
              ],
              if (linkExistingMode && !isEdit) ...[
                TextField(
                  controller: existingEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                  decoration: const InputDecoration(
                    labelText: 'Existing User Email *',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Adds an already registered Sapience LMS student directly to your institute.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ] else ...[
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name *',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  enabled: !isEdit,
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                  decoration: const InputDecoration(
                    labelText: 'Email Address *',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                if (!isEdit) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Custom Password (Optional)',
                      hintText: 'Leave blank to auto-generate',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        setSheetState(() => saving = true);
                        try {
                          if (linkExistingMode && !isEdit) {
                            final em = existingEmailCtrl.text.trim();
                            if (!em.contains('@')) {
                              throw Exception('Please enter a valid email.');
                            }
                            await AdminPeopleService.addExistingMember(em, 'student');
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            showAdminSnack(context, 'Student linked to institute.');
                          } else if (isEdit) {
                            await AdminPeopleService.updateUser(
                              existing['_id'].toString(),
                              {
                                'name': nameCtrl.text.trim(),
                                'phone': phoneCtrl.text.trim(),
                              },
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            showAdminSnack(context, 'Student updated.');
                          } else {
                            if (nameCtrl.text.trim().isEmpty || !emailCtrl.text.contains('@')) {
                              throw Exception('Name and valid email are required.');
                            }
                            final payload = <String, dynamic>{
                              'name': nameCtrl.text.trim(),
                              'email': emailCtrl.text.trim(),
                              'phone': phoneCtrl.text.trim(),
                              'role': 'student',
                              if (passCtrl.text.trim().isNotEmpty) 'password': passCtrl.text.trim(),
                            };
                            final res = await AdminPeopleService.createUser(payload);
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            final emailed = res['emailSent'] == true;
                            showAdminSnack(
                              context,
                              emailed
                                  ? 'Student created & credentials emailed.'
                                  : 'Student account created successfully.',
                            );
                          }
                          _load();
                        } catch (e) {
                          setSheetState(() => saving = false);
                          if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                        }
                      },
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                child: saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(isEdit ? 'Save Changes' : (linkExistingMode ? 'Link Student' : 'Create Student')),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleAction(Map<String, dynamic> student, String action) async {
    final id = student['_id']?.toString() ?? '';
    final name = student['name']?.toString() ?? 'Student';
    try {
      if (action == 'edit') {
        _openAddStudentSheet(existing: student);
        return;
      }
      if (action == 'toggle_block') {
        final shouldBlock = student['isBlocked'] != true;
        await AdminPeopleService.setUserBlocked(id, shouldBlock);
        if (mounted) showAdminSnack(context, shouldBlock ? '$name blocked.' : '$name unblocked.');
        _load();
        return;
      }
      if (action == 'remove') {
        final ok = await showAdminConfirmDialog(
          context,
          title: 'Remove from Institute',
          message: 'Remove $name from your institute? Their account remains on the platform.',
          confirmLabel: 'Remove',
          destructive: true,
        );
        if (!ok) return;
        await AdminPeopleService.removeUserFromInstitute(id);
        if (mounted) showAdminSnack(context, '$name removed from institute.');
        _load();
        return;
      }
      if (action == 'delete') {
        final ok = await showAdminConfirmDialog(
          context,
          title: 'Delete Student',
          message: 'Permanently delete $name? This cannot be undone.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (!ok) return;
        await AdminPeopleService.deleteUser(id);
        if (mounted) showAdminSnack(context, '$name deleted.');
        _load();
      }
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _handleRequest(String membershipId, bool approve) async {
    try {
      if (approve) {
        await AdminPeopleService.approveRequest(membershipId);
      } else {
        await AdminPeopleService.rejectRequest(membershipId);
      }
      if (mounted) showAdminSnack(context, approve ? 'Request approved.' : 'Request rejected.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = _filtered;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_students',
        onPressed: () => _openAddStudentSheet(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Student', style: TextStyle(fontWeight: FontWeight.w700)),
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
                      AdminMiniStatsRow(
                        items: [
                          (label: 'Total', value: '${_stats['total'] ?? _students.length}', color: AppColors.primary),
                          (label: 'Active', value: '${_stats['active'] ?? 0}', color: const Color(0xFF0E7C4A)),
                          (label: 'Blocked', value: '${_stats['inactive'] ?? 0}', color: const Color(0xFFC62828)),
                          (label: 'Requests', value: '${_requests.length}', color: const Color(0xFFD97706)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_requests.isNotEmpty) ...[
                        SapienceCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pending Join Requests (${_requests.length})',
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFFB45309)),
                              ),
                              const SizedBox(height: 8),
                              for (final req in _requests) _buildRequestTile(req),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      AdminSearchFilterBar(
                        controller: _searchCtrl,
                        hintText: 'Search students by name, email or phone...',
                        onChanged: (_) => setState(() {}),
                        selectedFilter: _filter,
                        onFilterSelected: (f) => setState(() => _filter = f),
                        filters: const [
                          (id: 'all', label: 'All'),
                          (id: 'active', label: 'Active'),
                          (id: 'blocked', label: 'Blocked'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        EmptyStateWidget(
                          icon: Icons.groups_outlined,
                          title: 'No Students Found',
                          subtitle: 'Tap "Add Student" to onboard students into your institute.',
                          actionText: 'Add Student',
                          onAction: () => _openAddStudentSheet(),
                        )
                      else
                        for (final s in items) ...[
                          SapienceCard(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => StudentDetailScreen(userId: s['_id'].toString()),
                              ),
                            ),
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                AdminAvatar(
                                  name: s['name']?.toString() ?? 'S',
                                  imageUrl: s['profileImage']?.toString(),
                                  radius: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s['name']?.toString() ?? 'Student',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: isDark ? Colors.white : AppColors.navy,
                                        ),
                                      ),
                                      Text(
                                        s['email']?.toString() ?? '',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark ? Colors.white60 : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Row(
                                        children: [
                                          AdminStatusPill(
                                            status: s['isBlocked'] == true ? 'blocked' : 'active',
                                          ),
                                          if ((s['phone']?.toString() ?? '').isNotEmpty) ...[
                                            const SizedBox(width: 8),
                                            Text(
                                              s['phone'].toString(),
                                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (act) => _handleAction(s, act),
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(value: 'edit', child: Text('Edit Details')),
                                    PopupMenuItem(
                                      value: 'toggle_block',
                                      child: Text(s['isBlocked'] == true ? 'Unblock' : 'Block Account'),
                                    ),
                                    const PopupMenuItem(value: 'remove', child: Text('Remove from Institute')),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete Permanently', style: TextStyle(color: AppColors.error)),
                                    ),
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

  Widget _buildRequestTile(Map<String, dynamic> req) {
    final user = (req['userId'] as Map?)?.cast<String, dynamic>() ?? {};
    final memId = req['_id']?.toString() ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          AdminAvatar(name: user['name']?.toString() ?? 'S', radius: 18, color: const Color(0xFFD97706)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user['name']?.toString() ?? 'Applicant', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                Text(user['email']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.check_circle_rounded, color: Color(0xFF0E7C4A)),
            onPressed: () => _handleRequest(memId, true),
          ),
          IconButton(
            icon: const Icon(Icons.cancel_rounded, color: Color(0xFFC62828)),
            onPressed: () => _handleRequest(memId, false),
          ),
        ],
      ),
    );
  }
}

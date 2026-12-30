import 'package:flutter/material.dart';
import '../../services/admin_people_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';
import 'tutor_detail_screen.dart';

class TutorsTab extends StatefulWidget {
  const TutorsTab({super.key});

  @override
  State<TutorsTab> createState() => _TutorsTabState();
}

class _TutorsTabState extends State<TutorsTab> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  List<Map<String, dynamic>> _tutors = [];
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
      if (_tutors.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        AdminPeopleService.getTutors(),
        AdminPeopleService.getPendingRequests('tutor').catchError((_) => <String, dynamic>{}),
      ]);
      final tRes = results[0];
      final rRes = results[1];
      if (!mounted) return;
      setState(() {
        _tutors = ((tRes['tutors'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _stats = (tRes['stats'] as Map?)?.cast<String, dynamic>() ?? {};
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
    return _tutors.where((t) {
      if (_filter == 'verified' && t['isVerified'] != true) return false;
      if (_filter == 'unverified' && t['isVerified'] == true) return false;
      if (_filter == 'blocked' && t['isBlocked'] != true) return false;
      if (q.isEmpty) return true;
      final name = (t['name'] ?? '').toString().toLowerCase();
      final email = (t['email'] ?? '').toString().toLowerCase();
      final subjects = (t['subjects'] is List ? (t['subjects'] as List).join(' ') : '').toLowerCase();
      return name.contains(q) || email.contains(q) || subjects.contains(q);
    }).toList();
  }

  void _openAddTutorSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: existing?['email']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: existing?['phone']?.toString() ?? '');
    final subjectsCtrl = TextEditingController(
      text: existing?['subjects'] is List ? (existing!['subjects'] as List).join(', ') : '',
    );
    final passCtrl = TextEditingController();
    final existingEmailCtrl = TextEditingController();
    bool linkExistingMode = false;
    bool saving = false;

    showAdminSheet(
      context,
      title: isEdit ? 'Edit Tutor' : 'Add Tutor / Faculty',
      subtitle: isEdit
          ? 'Update tutor profile information.'
          : 'Create a tutor account (credentials emailed) or link an existing user.',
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
                    labelText: 'Existing Tutor Email *',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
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
                const SizedBox(height: 12),
                TextField(
                  controller: subjectsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subjects (comma-separated)',
                    hintText: 'Mathematics, Physics',
                    prefixIcon: Icon(Icons.subject_rounded),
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
                            await AdminPeopleService.addExistingMember(existingEmailCtrl.text.trim(), 'tutor');
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            showAdminSnack(context, 'Tutor linked to institute.');
                          } else if (isEdit) {
                            await AdminPeopleService.updateUser(
                              existing['_id'].toString(),
                              {
                                'name': nameCtrl.text.trim(),
                                'phone': phoneCtrl.text.trim(),
                                'subjects': subjectsCtrl.text
                                    .split(',')
                                    .map((s) => s.trim())
                                    .where((s) => s.isNotEmpty)
                                    .toList(),
                              },
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            showAdminSnack(context, 'Tutor updated.');
                          } else {
                            if (nameCtrl.text.trim().isEmpty || !emailCtrl.text.contains('@')) {
                              throw Exception('Name and valid email are required.');
                            }
                            final res = await AdminPeopleService.createUser({
                              'name': nameCtrl.text.trim(),
                              'email': emailCtrl.text.trim(),
                              'phone': phoneCtrl.text.trim(),
                              'role': 'tutor',
                              'subjects': subjectsCtrl.text
                                  .split(',')
                                  .map((s) => s.trim())
                                  .where((s) => s.isNotEmpty)
                                  .toList(),
                              if (passCtrl.text.trim().isNotEmpty) 'password': passCtrl.text.trim(),
                            });
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            showAdminSnack(
                              context,
                              res['emailSent'] == true
                                  ? 'Tutor created & credentials emailed.'
                                  : 'Tutor account created.',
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
                    : Text(isEdit ? 'Save Changes' : (linkExistingMode ? 'Link Tutor' : 'Create Tutor')),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleAction(Map<String, dynamic> tutor, String action) async {
    final userId = tutor['_id']?.toString() ?? '';
    final tutorProfileId = tutor['tutorId']?.toString();
    final name = tutor['name']?.toString() ?? 'Tutor';
    try {
      if (action == 'edit') {
        _openAddTutorSheet(existing: tutor);
        return;
      }
      if (action == 'verify') {
        if (tutorProfileId == null || tutorProfileId.isEmpty) {
          showAdminSnack(context, 'Tutor profile ID missing.', isError: true);
          return;
        }
        final next = tutor['isVerified'] != true;
        await AdminPeopleService.verifyTutor(tutorProfileId, next);
        if (mounted) showAdminSnack(context, next ? '$name verified.' : '$name marked unverified.');
        _load();
        return;
      }
      if (action == 'toggle_block') {
        final next = tutor['isBlocked'] != true;
        await AdminPeopleService.setUserBlocked(userId, next);
        if (mounted) showAdminSnack(context, next ? '$name blocked.' : '$name unblocked.');
        _load();
        return;
      }
      if (action == 'remove') {
        final ok = await showAdminConfirmDialog(
          context,
          title: 'Remove Tutor',
          message: 'Remove $name from your institute?',
          confirmLabel: 'Remove',
          destructive: true,
        );
        if (!ok) return;
        await AdminPeopleService.removeUserFromInstitute(userId);
        if (mounted) showAdminSnack(context, '$name removed.');
        _load();
        return;
      }
      if (action == 'delete') {
        final ok = await showAdminConfirmDialog(
          context,
          title: 'Delete Tutor',
          message: 'Permanently delete $name? This cannot be undone.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (!ok) return;
        await AdminPeopleService.deleteUser(userId);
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
      if (mounted) showAdminSnack(context, approve ? 'Tutor request approved.' : 'Tutor request rejected.');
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
        heroTag: 'fab_tutors',
        onPressed: () => _openAddTutorSheet(),
        backgroundColor: const Color(0xFF0E7C4A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Tutor', style: TextStyle(fontWeight: FontWeight.w700)),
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
                          (label: 'Total', value: '${_stats['total'] ?? _tutors.length}', color: AppColors.primary),
                          (label: 'Active', value: '${_stats['active'] ?? 0}', color: const Color(0xFF0E7C4A)),
                          (label: 'Pending', value: '${_stats['pending'] ?? 0}', color: const Color(0xFFD97706)),
                          (label: 'Requests', value: '${_requests.length}', color: const Color(0xFF7C3AED)),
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
                                'Pending Faculty Requests (${_requests.length})',
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFFB45309)),
                              ),
                              const SizedBox(height: 8),
                              for (final req in _requests)
                                Builder(
                                  builder: (_) {
                                    final u = (req['userId'] as Map?)?.cast<String, dynamic>() ?? {};
                                    final memId = req['_id']?.toString() ?? '';
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Row(
                                        children: [
                                          AdminAvatar(name: u['name']?.toString() ?? 'T', radius: 18, color: const Color(0xFF0E7C4A)),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(u['name']?.toString() ?? 'Tutor', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                                Text(u['email']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: Colors.grey)),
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
                                  },
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      AdminSearchFilterBar(
                        controller: _searchCtrl,
                        hintText: 'Search tutors by name, email or subject...',
                        onChanged: (_) => setState(() {}),
                        selectedFilter: _filter,
                        onFilterSelected: (f) => setState(() => _filter = f),
                        filters: const [
                          (id: 'all', label: 'All'),
                          (id: 'verified', label: 'Verified'),
                          (id: 'unverified', label: 'Unverified'),
                          (id: 'blocked', label: 'Blocked'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        EmptyStateWidget(
                          icon: Icons.school_outlined,
                          title: 'No Tutors Found',
                          subtitle: 'Tap "Add Tutor" to onboard instructors into your institute.',
                          actionText: 'Add Tutor',
                          onAction: () => _openAddTutorSheet(),
                        )
                      else
                        for (final t in items) ...[
                          SapienceCard(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => TutorDetailScreen(userId: t['_id'].toString()),
                              ),
                            ),
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                AdminAvatar(
                                  name: t['name']?.toString() ?? 'T',
                                  imageUrl: t['profileImage']?.toString(),
                                  radius: 22,
                                  color: const Color(0xFF0E7C4A),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t['name']?.toString() ?? 'Tutor',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: isDark ? Colors.white : AppColors.navy,
                                        ),
                                      ),
                                      Text(
                                        t['email']?.toString() ?? '',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark ? Colors.white60 : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          AdminStatusPill(
                                            status: t['isVerified'] == true ? 'verified' : 'unverified',
                                          ),
                                          if (t['isBlocked'] == true)
                                            const AdminStatusPill(status: 'blocked'),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (act) => _handleAction(t, act),
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(value: 'edit', child: Text('Edit Details')),
                                    PopupMenuItem(
                                      value: 'verify',
                                      child: Text(t['isVerified'] == true ? 'Mark Unverified' : 'Verify Tutor'),
                                    ),
                                    PopupMenuItem(
                                      value: 'toggle_block',
                                      child: Text(t['isBlocked'] == true ? 'Unblock' : 'Block Account'),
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
}

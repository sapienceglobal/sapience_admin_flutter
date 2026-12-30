import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_auth_provider.dart';
import '../../services/admin_people_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class InvitesTab extends StatefulWidget {
  const InvitesTab({super.key});

  @override
  State<InvitesTab> createState() => _InvitesTabState();
}

class _InvitesTabState extends State<InvitesTab> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  bool _allowInvites = true;
  List<Map<String, dynamic>> _invites = [];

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
      if (_invites.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AdminAuthProvider>();
      final results = await Future.wait([
        AdminPeopleService.getInvites(status: _filter),
        auth.refreshInstitute(),
      ]);
      final res = results[0] as Map<String, dynamic>;
      final data = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final instSettings = (auth.institute?['instituteSettings'] as Map?)?.cast<String, dynamic>() ?? {};

      if (!mounted) return;
      setState(() {
        _invites = ((data['invites'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _allowInvites = instSettings['allowInvites'] != false;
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
    if (q.isEmpty) return _invites;
    return _invites.where((i) {
      final n = (i['name'] ?? '').toString().toLowerCase();
      final e = (i['email'] ?? '').toString().toLowerCase();
      return n.contains(q) || e.contains(q);
    }).toList();
  }

  void _openBulkInviteSheet() {
    final rows = <Map<String, dynamic>>[
      {'name': TextEditingController(), 'email': TextEditingController(), 'role': 'student'},
    ];
    List<Map<String, dynamic>> csvRows = [];
    String? csvName;
    bool isCsvMode = false;
    bool submitting = false;

    showAdminSheet(
      context,
      title: 'Send Invitations',
      subtitle: 'Invite students or tutors manually or upload a CSV (name,email,role).',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> pickCsv() async {
            final result = await FilePicker.platform.pickFiles(
              type: FileType.custom,
              allowedExtensions: ['csv'],
            );
            if (result == null || result.files.single.path == null) return;
            final file = File(result.files.single.path!);
            final content = await file.readAsString();
            final lines = content.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).toList();
            if (lines.isEmpty) return;
            final start = lines.first.toLowerCase().contains('name') ? 1 : 0;
            final parsed = <Map<String, dynamic>>[];
            for (int i = start; i < lines.length; i++) {
              final parts = lines[i].split(',').map((s) => s.trim().replaceAll('"', '')).toList();
              if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].contains('@')) {
                final role = (parts.length >= 3 ? parts[2] : 'student').toLowerCase();
                parsed.add({
                  'name': parts[0],
                  'email': parts[1],
                  'role': role == 'tutor' ? 'tutor' : 'student',
                });
              }
            }
            setSheetState(() {
              csvName = result.files.single.name;
              csvRows = parsed;
            });
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Manual Form'), icon: Icon(Icons.edit_note_rounded, size: 16)),
                  ButtonSegment(value: true, label: Text('CSV Upload'), icon: Icon(Icons.upload_file_rounded, size: 16)),
                ],
                selected: {isCsvMode},
                onSelectionChanged: (s) => setSheetState(() => isCsvMode = s.first),
              ),
              const SizedBox(height: 16),
              if (isCsvMode) ...[
                OutlinedButton.icon(
                  onPressed: pickCsv,
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(csvName ?? 'Choose CSV File'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Format: name,email,role (student or tutor). First header row is skipped automatically.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                if (csvRows.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('Ready to send: ${csvRows.length} invites', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0E7C4A))),
                  const SizedBox(height: 8),
                  for (final r in csvRows.take(5))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('• ${r['name']} (${r['email']}) — ${r['role']}', style: const TextStyle(fontSize: 12)),
                    ),
                  if (csvRows.length > 5) Text('...and ${csvRows.length - 5} more', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                ],
              ] else ...[
                for (int i = 0; i < rows.length; i++) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text('Invite #${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                            const Spacer(),
                            if (rows.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                onPressed: () => setSheetState(() => rows.removeAt(i)),
                              ),
                          ],
                        ),
                        TextField(
                          controller: rows[i]['name'] as TextEditingController,
                          decoration: const InputDecoration(labelText: 'Full Name', isDense: true),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: rows[i]['email'] as TextEditingController,
                          keyboardType: TextInputType.emailAddress,
                          textCapitalization: TextCapitalization.none,
                          decoration: const InputDecoration(labelText: 'Email Address', isDense: true),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: rows[i]['role'] as String,
                          decoration: const InputDecoration(labelText: 'Role', isDense: true),
                          items: const [
                            DropdownMenuItem(value: 'student', child: Text('Student')),
                            DropdownMenuItem(value: 'tutor', child: Text('Tutor')),
                          ],
                          onChanged: (v) {
                            if (v != null) setSheetState(() => rows[i]['role'] = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                TextButton.icon(
                  onPressed: () => setSheetState(() {
                    rows.add({'name': TextEditingController(), 'email': TextEditingController(), 'role': 'student'});
                  }),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Another Row'),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: submitting
                    ? null
                    : () async {
                        final payload = isCsvMode
                            ? csvRows
                            : rows
                                .map((r) => {
                                      'name': (r['name'] as TextEditingController).text.trim(),
                                      'email': (r['email'] as TextEditingController).text.trim(),
                                      'role': r['role'] as String,
                                    })
                                .where((r) => (r['name'] as String).isNotEmpty && (r['email'] as String).contains('@'))
                                .toList();
                        if (payload.isEmpty) {
                          showAdminSnack(ctx, 'Add at least one valid name and email.', isError: true);
                          return;
                        }
                        setSheetState(() => submitting = true);
                        try {
                          final res = await AdminPeopleService.sendBulkInvites(
                            payload,
                            type: isCsvMode ? 'csv' : 'form',
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          showAdminSnack(context, res['message']?.toString() ?? 'Invitations dispatched.');
                          _load();
                        } catch (e) {
                          setSheetState(() => submitting = false);
                          if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                        }
                      },
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                child: submitting
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Dispatch Invitations'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _resend(String id) async {
    try {
      await AdminPeopleService.resendInvite(id);
      if (mounted) showAdminSnack(context, 'Invite resent.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _revoke(String id) async {
    final ok = await showAdminConfirmDialog(
      context,
      title: 'Revoke Invite',
      message: 'Are you sure you want to revoke this invitation link?',
      confirmLabel: 'Revoke',
      destructive: true,
    );
    if (!ok) return;
    try {
      await AdminPeopleService.revokeInvite(id);
      if (mounted) showAdminSnack(context, 'Invite revoked.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    final pending = _invites.where((i) => i['status'] == 'pending').length;
    final accepted = _invites.where((i) => i['status'] == 'accepted').length;
    final expired = _invites.where((i) => i['status'] == 'expired' || i['status'] == 'revoked').length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_invites',
        onPressed: _allowInvites ? _openBulkInviteSheet : null,
        backgroundColor: _allowInvites ? AppColors.primary : Colors.grey,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.send_rounded),
        label: const Text('Invite', style: TextStyle(fontWeight: FontWeight.w700)),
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
                      if (!_allowInvites) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFCD34D)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Color(0xFFB45309)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Invite links are disabled in Institute Settings. Enable them in Settings or add users directly.',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      Container(
                        padding: const EdgeInsets.all(11),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Use Invites for bulk CSV onboarding or letting users set their own password. Use Students/Tutors to create accounts instantly.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.navy),
                        ),
                      ),
                      AdminMiniStatsRow(
                        items: [
                          (label: 'Total', value: '${_invites.length}', color: AppColors.primary),
                          (label: 'Pending', value: '$pending', color: const Color(0xFFD97706)),
                          (label: 'Accepted', value: '$accepted', color: const Color(0xFF0E7C4A)),
                          (label: 'Expired', value: '$expired', color: const Color(0xFFC62828)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AdminSearchFilterBar(
                        controller: _searchCtrl,
                        hintText: 'Search invites by name or email...',
                        onChanged: (_) => setState(() {}),
                        selectedFilter: _filter,
                        onFilterSelected: (f) {
                          setState(() => _filter = f);
                          _load();
                        },
                        filters: const [
                          (id: 'all', label: 'All'),
                          (id: 'pending', label: 'Pending'),
                          (id: 'accepted', label: 'Accepted'),
                          (id: 'expired', label: 'Expired'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        const EmptyStateWidget(
                          icon: Icons.mark_email_read_outlined,
                          title: 'No Invitations',
                          subtitle: 'Send invite links individually or via CSV upload.',
                        )
                      else
                        for (final inv in items) ...[
                          SapienceCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                AdminAvatar(
                                  name: inv['name']?.toString() ?? 'I',
                                  radius: 20,
                                  color: const Color(0xFF0284C7),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(inv['name']?.toString() ?? 'Invitee', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                      Text(inv['email']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        spacing: 6,
                                        children: [
                                          AdminStatusPill(status: inv['status']?.toString() ?? 'pending'),
                                          AdminStatusPill(
                                            status: inv['role']?.toString() == 'tutor' ? 'verified' : 'active',
                                            label: (inv['role']?.toString() ?? 'student').toUpperCase(),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (inv['status'] == 'pending') ...[
                                  IconButton(
                                    tooltip: 'Resend',
                                    icon: const Icon(Icons.refresh_rounded, color: AppColors.primary, size: 20),
                                    onPressed: () => _resend(inv['_id'].toString()),
                                  ),
                                  IconButton(
                                    tooltip: 'Revoke',
                                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                                    onPressed: () => _revoke(inv['_id'].toString()),
                                  ),
                                ],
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

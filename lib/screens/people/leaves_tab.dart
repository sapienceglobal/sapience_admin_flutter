import 'package:flutter/material.dart';
import '../../services/admin_people_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class LeavesTab extends StatefulWidget {
  const LeavesTab({super.key});

  @override
  State<LeavesTab> createState() => _LeavesTabState();
}

class _LeavesTabState extends State<LeavesTab> {
  bool _loading = true;
  String? _error;
  String _statusFilter = 'all';
  List<Map<String, dynamic>> _leaves = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      if (_leaves.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final res = await AdminPeopleService.getLeaves(status: _statusFilter);
      if (!mounted) return;
      setState(() {
        _leaves = ((res['leaves'] as List?) ?? [])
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

  Future<void> _decide(Map<String, dynamic> leave, String status) async {
    final commentCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('${status == 'approved' ? 'Approve' : 'Reject'} Leave Request'),
        content: TextField(
          controller: commentCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Admin Comment (Optional)',
            hintText: 'Add a note for the applicant',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: status == 'approved' ? const Color(0xFF0E7C4A) : AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(status == 'approved' ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await AdminPeopleService.updateLeaveStatus(
        leave['_id'].toString(),
        status,
        adminComment: commentCtrl.text.trim(),
      );
      if (mounted) showAdminSnack(context, 'Leave request $status.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? ErrorRetryWidget(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
                  children: [
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final f in [
                            (id: 'all', label: 'All'),
                            (id: 'pending', label: 'Pending'),
                            (id: 'approved', label: 'Approved'),
                            (id: 'rejected', label: 'Rejected'),
                          ]) ...[
                            ChoiceChip(
                              label: Text(f.label),
                              selected: _statusFilter == f.id,
                              onSelected: (_) {
                                setState(() => _statusFilter = f.id);
                                _load();
                              },
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: _statusFilter == f.id ? Colors.white : null,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_leaves.isEmpty)
                      const EmptyStateWidget(
                        icon: Icons.event_available_outlined,
                        title: 'No Leave Requests',
                        subtitle: 'Submitted tutor and student leave requests appear here.',
                      )
                    else
                      for (final l in _leaves) ...[
                        Builder(
                          builder: (_) {
                            final u = (l['userId'] as Map?)?.cast<String, dynamic>() ?? {};
                            final status = l['status']?.toString() ?? 'pending';
                            return SapienceCard(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      AdminAvatar(
                                        name: u['name']?.toString() ?? 'U',
                                        imageUrl: u['profileImage']?.toString(),
                                        radius: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(u['name']?.toString() ?? 'User', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                            Text(
                                              '${formatDateShort(l['startDate'])} → ${formatDateShort(l['endDate'])}',
                                              style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                                            ),
                                          ],
                                        ),
                                      ),
                                      AdminStatusPill(status: status),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(l['reason']?.toString() ?? '', style: const TextStyle(fontSize: 13)),
                                  if ((l['adminComment']?.toString() ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Note: ${l['adminComment']}',
                                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey),
                                    ),
                                  ],
                                  if (status == 'pending') ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () => _decide(l, 'rejected'),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppColors.error,
                                              side: const BorderSide(color: AppColors.error),
                                            ),
                                            child: const Text('Reject'),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () => _decide(l, 'approved'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(0xFF0E7C4A),
                                              foregroundColor: Colors.white,
                                            ),
                                            child: const Text('Approve'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                  ],
                ),
              );
  }
}

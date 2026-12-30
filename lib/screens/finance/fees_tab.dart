import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../services/admin_people_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class FeesTab extends StatefulWidget {
  const FeesTab({super.key});

  @override
  State<FeesTab> createState() => _FeesTabState();
}

class _FeesTabState extends State<FeesTab> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  List<Map<String, dynamic>> _fees = [];
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _batches = [];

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
      if (_fees.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        AdminOperationsService.getFees(),
        AdminPeopleService.getStudents().catchError((_) => <String, dynamic>{}),
        AdminOperationsService.getBatches().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      setState(() {
        _fees = ((results[0]['fees'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _students = ((results[1]['students'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _batches = ((results[2]['batches'] as List?) ?? [])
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

  void _openIssueFeeSheet() {
    String targetType = 'student';
    String? targetId = _students.isNotEmpty ? _students.first['_id'].toString() : null;
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime? dueDate;
    bool saving = false;

    showAdminSheet(
      context,
      title: 'Issue Fee Invoice',
      subtitle: 'Assign a tuition or institute fee to a student or an entire batch.',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          final targetList = targetType == 'student' ? _students : _batches;
          final validTargetId = targetList.any((e) => e['_id'].toString() == targetId)
              ? targetId
              : (targetList.isNotEmpty ? targetList.first['_id'].toString() : null);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'student', label: Text('Single Student')),
                  ButtonSegment(value: 'batch', label: Text('Entire Batch')),
                ],
                selected: {targetType},
                onSelectionChanged: (s) {
                  setSheetState(() {
                    targetType = s.first;
                    final list = targetType == 'student' ? _students : _batches;
                    targetId = list.isNotEmpty ? list.first['_id'].toString() : null;
                  });
                },
              ),
              const SizedBox(height: 14),
              if (targetList.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('No ${targetType}s available yet. Create one first.'),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: validTargetId,
                  decoration: InputDecoration(
                    labelText: targetType == 'student' ? 'Select Student *' : 'Select Batch *',
                  ),
                  items: targetList
                      .map((item) => DropdownMenuItem(
                            value: item['_id'].toString(),
                            child: Text(item['name']?.toString() ?? 'Item'),
                          ))
                      .toList(),
                  onChanged: (v) => setSheetState(() => targetId = v),
                ),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Fee Title *', hintText: 'e.g. Q1 Tuition Fee')),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (₹) *'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_rounded, size: 17),
                label: Text(dueDate != null ? 'Due: ${formatDateShort(dueDate)}' : 'Select Due Date (Optional)'),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now().add(const Duration(days: 15)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) setSheetState(() => dueDate = picked);
                },
              ),
              const SizedBox(height: 12),
              TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description (Optional)')),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: saving || validTargetId == null
                    ? null
                    : () async {
                        final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                        if (titleCtrl.text.trim().isEmpty || amount <= 0) {
                          showAdminSnack(ctx, 'Enter a valid title and amount.', isError: true);
                          return;
                        }
                        setSheetState(() => saving = true);
                        try {
                          final res = await AdminOperationsService.issueFee({
                            'targetType': targetType,
                            'targetId': validTargetId,
                            'title': titleCtrl.text.trim(),
                            'amount': amount,
                            if (dueDate != null) 'dueDate': dueDate!.toIso8601String(),
                            if (descCtrl.text.trim().isNotEmpty) 'description': descCtrl.text.trim(),
                          });
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          showAdminSnack(context, res['message']?.toString() ?? 'Fee issued.');
                          _load();
                        } catch (e) {
                          setSheetState(() => saving = false);
                          if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                        }
                      },
                child: saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Issue Fee'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _updateStatus(String id, String status) async {
    try {
      await AdminOperationsService.updateFeeStatus(id, status);
      if (mounted) showAdminSnack(context, 'Fee marked as $status.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteFee(String id) async {
    final ok = await showAdminConfirmDialog(
      context,
      title: 'Delete Fee Record',
      message: 'Remove this fee invoice permanently?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await AdminOperationsService.deleteFee(id);
      if (mounted) showAdminSnack(context, 'Fee deleted.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final collected = _fees.where((f) => f['status'] == 'paid').fold<double>(0, (s, f) => s + ((f['amount'] as num?)?.toDouble() ?? 0));
    final pending = _fees.where((f) => f['status'] != 'paid').fold<double>(0, (s, f) => s + ((f['amount'] as num?)?.toDouble() ?? 0));
    final q = _searchCtrl.text.trim().toLowerCase();
    final items = _fees.where((f) {
      final st = (f['status'] ?? 'created').toString();
      if (_filter == 'paid' && st != 'paid') return false;
      if (_filter == 'pending' && st != 'created') return false;
      if (_filter == 'failed' && st != 'failed') return false;
      if (q.isEmpty) return true;
      final title = (f['title'] ?? '').toString().toLowerCase();
      final studentName = ((f['studentId'] is Map ? f['studentId']['name'] : '') ?? '').toString().toLowerCase();
      return title.contains(q) || studentName.contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_fees',
        onPressed: _openIssueFeeSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_card_rounded),
        label: const Text('Issue Fee', style: TextStyle(fontWeight: FontWeight.w700)),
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
                      Row(
                        children: [
                          Expanded(
                            child: AdminKpiCard(
                              icon: Icons.check_circle_outline_rounded,
                              label: 'Collected',
                              value: formatInr(collected),
                              accentColor: const Color(0xFF0E7C4A),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AdminKpiCard(
                              icon: Icons.schedule_rounded,
                              label: 'Pending',
                              value: formatInr(pending),
                              accentColor: const Color(0xFFD97706),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AdminSearchFilterBar(
                        controller: _searchCtrl,
                        hintText: 'Search fee title or student...',
                        onChanged: (_) => setState(() {}),
                        selectedFilter: _filter,
                        onFilterSelected: (f) => setState(() => _filter = f),
                        filters: const [
                          (id: 'all', label: 'All'),
                          (id: 'paid', label: 'Paid'),
                          (id: 'pending', label: 'Pending'),
                          (id: 'failed', label: 'Failed'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        EmptyStateWidget(
                          icon: Icons.receipt_long_outlined,
                          title: 'No Fee Invoices',
                          subtitle: 'Issue fees to students or batches to track payments.',
                          actionText: 'Issue Fee',
                          onAction: _openIssueFeeSheet,
                        )
                      else
                        for (final f in items) ...[
                          Builder(
                            builder: (_) {
                              final st = (f['studentId'] is Map) ? f['studentId'] as Map : {};
                              final status = f['status']?.toString() ?? 'created';
                              return SapienceCard(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(f['title']?.toString() ?? 'Fee Invoice', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                          Text(
                                            '${st['name'] ?? 'Student'} · Due ${formatDateShort(f['dueDate'])}',
                                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Text(
                                                formatInr(f['amount'] as num?),
                                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary),
                                              ),
                                              const SizedBox(width: 8),
                                              AdminStatusPill(
                                                status: status,
                                                label: status == 'created' ? 'Pending' : null,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (a) {
                                        if (a == 'paid') _updateStatus(f['_id'].toString(), 'paid');
                                        if (a == 'created') _updateStatus(f['_id'].toString(), 'created');
                                        if (a == 'delete') _deleteFee(f['_id'].toString());
                                      },
                                      itemBuilder: (_) => [
                                        if (status != 'paid') const PopupMenuItem(value: 'paid', child: Text('Mark Paid')),
                                        if (status == 'paid') const PopupMenuItem(value: 'created', child: Text('Mark Pending')),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete', style: TextStyle(color: AppColors.error)),
                                        ),
                                      ],
                                    ),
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

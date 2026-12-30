import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class PayoutsTab extends StatefulWidget {
  const PayoutsTab({super.key});

  @override
  State<PayoutsTab> createState() => _PayoutsTabState();
}

class _PayoutsTabState extends State<PayoutsTab> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  List<Map<String, dynamic>> _payouts = [];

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
      if (_payouts.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final res = await AdminOperationsService.getPayouts(
        status: _filter,
        search: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _payouts = ((res['payouts'] as List?) ?? [])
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

  void _openProcessSheet(Map<String, dynamic> payout) {
    String status = payout['status'] == 'processing' ? 'paid' : 'processing';
    final txCtrl = TextEditingController(text: payout['transactionId']?.toString() ?? '');
    final notesCtrl = TextEditingController(text: payout['adminNotes']?.toString() ?? '');
    bool saving = false;

    showAdminSheet(
      context,
      title: 'Process Payout',
      subtitle: 'Amount: ${formatInr(payout['amount'] as num?)}',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: status,
              decoration: const InputDecoration(labelText: 'Update Status'),
              items: const [
                DropdownMenuItem(value: 'processing', child: Text('Processing')),
                DropdownMenuItem(value: 'paid', child: Text('Paid')),
                DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
              ],
              onChanged: (v) {
                if (v != null) setSheetState(() => status = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(controller: txCtrl, decoration: const InputDecoration(labelText: 'Transaction / UTR ID')),
            const SizedBox(height: 12),
            TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Admin Notes')),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setSheetState(() => saving = true);
                      try {
                        await AdminOperationsService.updatePayoutStatus(
                          payout['_id'].toString(),
                          {
                            'status': status,
                            if (txCtrl.text.trim().isNotEmpty) 'transactionId': txCtrl.text.trim(),
                            if (notesCtrl.text.trim().isNotEmpty) 'adminNotes': notesCtrl.text.trim(),
                          },
                        );
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!mounted) return;
                        showAdminSnack(context, 'Payout marked as $status.');
                        _load();
                      } catch (e) {
                        setSheetState(() => saving = false);
                        if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                      }
                    },
              child: const Text('Update Payout'),
            ),
          ],
        ),
      ),
    );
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
                    AdminSearchFilterBar(
                      controller: _searchCtrl,
                      hintText: 'Search tutor or transaction ID...',
                      onChanged: (_) => _load(),
                      selectedFilter: _filter,
                      onFilterSelected: (f) {
                        setState(() => _filter = f);
                        _load();
                      },
                      filters: const [
                        (id: 'all', label: 'All'),
                        (id: 'pending', label: 'Pending'),
                        (id: 'processing', label: 'Processing'),
                        (id: 'paid', label: 'Paid'),
                        (id: 'rejected', label: 'Rejected'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_payouts.isEmpty)
                      const EmptyStateWidget(
                        icon: Icons.account_balance_outlined,
                        title: 'No Payout Requests',
                        subtitle: 'Tutor payout withdrawal requests will appear here.',
                      )
                    else
                      for (final p in _payouts) ...[
                        Builder(
                          builder: (_) {
                            final tutorObj = p['tutorId'] is Map ? p['tutorId'] as Map : {};
                            final userObj = tutorObj['userId'] is Map ? tutorObj['userId'] as Map : {};
                            final bank = p['bankDetails'] is Map ? p['bankDetails'] as Map : {};
                            final status = p['status']?.toString() ?? 'pending';
                            return SapienceCard(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      AdminAvatar(name: userObj['name']?.toString() ?? 'T', radius: 20, color: const Color(0xFF0E7C4A)),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(userObj['name']?.toString() ?? 'Tutor', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                            Text(formatDateShort(p['createdAt']), style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(formatInr(p['amount'] as num?), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
                                          const SizedBox(height: 3),
                                          AdminStatusPill(status: status),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if ((bank['bankName']?.toString() ?? '').isNotEmpty ||
                                      (bank['upiId']?.toString() ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      [
                                        if ((bank['bankName']?.toString() ?? '').isNotEmpty) bank['bankName'].toString(),
                                        if ((bank['upiId']?.toString() ?? '').isNotEmpty) 'UPI: ${bank['upiId']}',
                                      ].join(' · '),
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                  ],
                                  if (status != 'paid') ...[
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: ElevatedButton.icon(
                                        onPressed: () => _openProcessSheet(p),
                                        icon: const Icon(Icons.edit_rounded, size: 15),
                                        label: const Text('Process'),
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        ),
                                      ),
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

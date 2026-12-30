import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class BranchesTab extends StatefulWidget {
  const BranchesTab({super.key});

  @override
  State<BranchesTab> createState() => _BranchesTabState();
}

class _BranchesTabState extends State<BranchesTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _branches = [];
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      if (_branches.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final res = await AdminOperationsService.getFacilities();
      if (!mounted) return;
      setState(() {
        _branches = ((res['facilities'] ?? res['data']) as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _stats = (res['stats'] as Map?)?.cast<String, dynamic>() ?? {};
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

  void _openBranchSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final addr = (existing?['address'] as Map?)?.cast<String, dynamic>() ?? {};
    final nameCtrl = TextEditingController(text: existing?['campusName']?.toString() ?? '');
    final codeCtrl = TextEditingController(text: existing?['branchCode']?.toString() ?? '');
    final cityCtrl = TextEditingController(text: addr['city']?.toString() ?? '');
    final stateCtrl = TextEditingController(text: addr['state']?.toString() ?? '');
    final streetCtrl = TextEditingController(text: addr['street']?.toString() ?? '');
    final personCtrl = TextEditingController(text: existing?['contactPerson']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: existing?['contactPhone']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: existing?['contactEmail']?.toString() ?? '');
    String status = existing?['status']?.toString() ?? 'active';
    bool saving = false;

    showAdminSheet(
      context,
      title: isEdit ? 'Edit Branch' : 'Add Campus / Branch',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Campus / Branch Name *')),
            const SizedBox(height: 12),
            TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Branch Code')),
            const SizedBox(height: 12),
            TextField(controller: streetCtrl, decoration: const InputDecoration(labelText: 'Street Address')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: stateCtrl, decoration: const InputDecoration(labelText: 'State'))),
              ],
            ),
            const SizedBox(height: 12),
            TextField(controller: personCtrl, decoration: const InputDecoration(labelText: 'Contact Person')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email'))),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: ['active', 'inactive', 'pending'].contains(status) ? status : 'active',
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('Active')),
                DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                DropdownMenuItem(value: 'pending', child: Text('Pending')),
              ],
              onChanged: (v) {
                if (v != null) setSheetState(() => status = v);
              },
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().isEmpty) {
                        showAdminSnack(ctx, 'Branch name is required.', isError: true);
                        return;
                      }
                      setSheetState(() => saving = true);
                      try {
                        final body = {
                          'campusName': nameCtrl.text.trim(),
                          'branchCode': codeCtrl.text.trim(),
                          'address': {
                            'street': streetCtrl.text.trim(),
                            'city': cityCtrl.text.trim(),
                            'state': stateCtrl.text.trim(),
                          },
                          'contactPerson': personCtrl.text.trim(),
                          'contactPhone': phoneCtrl.text.trim(),
                          'contactEmail': emailCtrl.text.trim(),
                          'status': status,
                        };
                        if (isEdit) {
                          await AdminOperationsService.updateFacility(existing['_id'].toString(), body);
                        } else {
                          await AdminOperationsService.createFacility(body);
                        }
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!mounted) return;
                        showAdminSnack(context, isEdit ? 'Branch updated.' : 'Branch added.');
                        _load();
                      } catch (e) {
                        setSheetState(() => saving = false);
                        if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                      }
                    },
              child: Text(isEdit ? 'Save Changes' : 'Add Branch'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(Map<String, dynamic> b) async {
    final ok = await showAdminConfirmDialog(
      context,
      title: 'Delete Branch',
      message: 'Delete "${b['campusName']}"?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await AdminOperationsService.deleteFacility(b['_id'].toString());
      if (mounted) showAdminSnack(context, 'Branch deleted.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_branches',
        onPressed: () => _openBranchSheet(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('Add Branch', style: TextStyle(fontWeight: FontWeight.w700)),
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
                          (label: 'Total', value: '${_stats['total'] ?? _branches.length}', color: AppColors.primary),
                          (label: 'Active', value: '${_stats['active'] ?? 0}', color: const Color(0xFF0E7C4A)),
                          (label: 'Inactive', value: '${_stats['inactive'] ?? 0}', color: const Color(0xFFC62828)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_branches.isEmpty)
                        EmptyStateWidget(
                          icon: Icons.business_outlined,
                          title: 'No Branches Yet',
                          subtitle: 'Add campus locations and branch contact details.',
                          actionText: 'Add Branch',
                          onAction: () => _openBranchSheet(),
                        )
                      else
                        for (final b in _branches) ...[
                          SapienceCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 22,
                                  backgroundColor: AppColors.primarySoft,
                                  child: Icon(Icons.business_rounded, color: AppColors.primary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(b['campusName']?.toString() ?? 'Branch', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                                      Text(
                                        [
                                          if ((b['address'] is Map) && (b['address']['city']?.toString().isNotEmpty ?? false))
                                            b['address']['city'].toString(),
                                          if (b['contactPhone']?.toString().isNotEmpty ?? false)
                                            b['contactPhone'].toString(),
                                        ].join(' · '),
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                      ),
                                      const SizedBox(height: 5),
                                      AdminStatusPill(status: b['status']?.toString() ?? 'active'),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (a) {
                                    if (a == 'edit') _openBranchSheet(existing: b);
                                    if (a == 'delete') _delete(b);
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

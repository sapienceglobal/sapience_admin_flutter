import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class BatchDetailScreen extends StatefulWidget {
  final String batchId;
  const BatchDetailScreen({super.key, required this.batchId});

  @override
  State<BatchDetailScreen> createState() => _BatchDetailScreenState();
}

class _BatchDetailScreenState extends State<BatchDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _batch;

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
      final res = await AdminOperationsService.getBatchDetails(widget.batchId);
      if (!mounted) return;
      setState(() {
        _batch = (res['batch'] as Map?)?.cast<String, dynamic>();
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

  void _postAnnouncementSheet() {
    final msgCtrl = TextEditingController();
    bool sending = false;
    showAdminSheet(
      context,
      title: 'Post Batch Announcement',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: msgCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Announcement Message',
                hintText: 'Share updates with all students in this batch...',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: sending
                  ? null
                  : () async {
                      if (msgCtrl.text.trim().isEmpty) return;
                      setSheetState(() => sending = true);
                      try {
                        await AdminOperationsService.addBatchAnnouncement(
                          widget.batchId,
                          msgCtrl.text.trim(),
                        );
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!mounted) return;
                        showAdminSnack(context, 'Announcement posted.');
                        _load();
                      } catch (e) {
                        setSheetState(() => sending = false);
                        if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                      }
                    },
              child: const Text('Post Announcement'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = _batch;
    final students = ((b?['students'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Batch Details')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _postAnnouncementSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('Announce'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || b == null
              ? ErrorRetryWidget(message: _error ?? 'Batch not found', onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                    children: [
                      SapienceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(b['name']?.toString() ?? 'Batch', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                ),
                                AdminStatusPill(status: b['status']?.toString() ?? 'active'),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if ((b['scheduleDescription']?.toString() ?? '').isNotEmpty)
                              Text(b['scheduleDescription'].toString(), style: const TextStyle(fontSize: 13, color: Colors.grey)),
                            const SizedBox(height: 6),
                            Text(
                              '${formatDateShort(b['startDate'])} → ${formatDateShort(b['endDate'])}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('Enrolled Students (${students.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      if (students.isEmpty)
                        const SapienceCard(
                          padding: EdgeInsets.all(18),
                          child: Center(child: Text('No students in this batch.', style: TextStyle(color: Colors.grey))),
                        )
                      else
                        for (final s in students) ...[
                          SapienceCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                AdminAvatar(name: s['name']?.toString() ?? 'S', imageUrl: s['profileImage']?.toString(), radius: 18),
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

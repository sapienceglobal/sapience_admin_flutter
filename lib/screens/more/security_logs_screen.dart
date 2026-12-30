import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class SecurityLogsScreen extends StatefulWidget {
  const SecurityLogsScreen({super.key});

  @override
  State<SecurityLogsScreen> createState() => _SecurityLogsScreenState();
}

class _SecurityLogsScreenState extends State<SecurityLogsScreen> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _logs = [];
  List<Map<String, dynamic>> _sessions = [];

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
      final results = await Future.wait([
        AdminOperationsService.getSystemLogs(page: 1, limit: 30),
        AdminOperationsService.getActiveSessions().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      setState(() {
        _logs = ((results[0]['logs'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _sessions = ((results[1]['sessions'] as List?) ?? [])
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

  Future<void> _revokeSession(String id) async {
    try {
      await AdminOperationsService.revokeSession(id);
      if (mounted) showAdminSnack(context, 'Session revoked.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security & Activity Logs')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryWidget(message: _error!, onRetry: _load)
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                      child: SapienceSegmentedTabs(
                        currentIndex: _tab,
                        tabs: const ['Activity Logs', 'Active Sessions'],
                        onChanged: (i) => setState(() => _tab = i),
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _load,
                        child: _tab == 0 ? _buildLogs() : _buildSessions(),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildLogs() {
    if (_logs.isEmpty) {
      return ListView(
        children: const [
          EmptyStateWidget(
            icon: Icons.history_rounded,
            title: 'No Logs Found',
            subtitle: 'Institute activity logs will appear here.',
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _logs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final l = _logs[i];
        final severity = l['severity']?.toString() ?? 'info';
        return SapienceCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                severity == 'warning'
                    ? Icons.warning_amber_rounded
                    : severity == 'success'
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                color: severity == 'warning'
                    ? const Color(0xFFD97706)
                    : severity == 'success'
                        ? const Color(0xFF0E7C4A)
                        : AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l['type']?.toString() ?? 'Event',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                        AdminStatusPill(status: severity),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(l['message']?.toString() ?? '', style: const TextStyle(fontSize: 12.5)),
                    const SizedBox(height: 4),
                    Text(formatDateTimeShort(l['timestamp']), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSessions() {
    if (_sessions.isEmpty) {
      return ListView(
        children: const [
          EmptyStateWidget(
            icon: Icons.devices_rounded,
            title: 'No Active Sessions',
            subtitle: 'Logged-in devices will appear here.',
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _sessions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final s = _sessions[i];
        final isCurrent = s['isCurrent'] == true;
        return SapienceCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primarySoft,
                child: Icon(Icons.devices_rounded, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s['browser']?.toString() ?? 'Device',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (isCurrent) const AdminStatusPill(status: 'active', label: 'Current'),
                      ],
                    ),
                    Text(
                      '${s['ip'] ?? 'Unknown IP'} · ${formatDateTimeShort(s['lastActive'])}',
                      style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              if (!isCurrent && s['_id'] != null)
                IconButton(
                  icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
                  onPressed: () => _revokeSession(s['_id'].toString()),
                ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_auth_provider.dart';
import '../../services/admin_dashboard_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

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
      final res = await AdminDashboardService.getNotifications(page: 1, limit: 50);
      final raw = res['notifications'];
      final list = raw is List
          ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
      context.read<AdminAuthProvider>().refreshUnreadNotifications();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _markAllRead() async {
    try {
      await AdminDashboardService.markAllNotificationsRead();
      if (!mounted) return;
      setState(() {
        _items = _items.map((n) => {...n, 'isRead': true}).toList();
      });
      context.read<AdminAuthProvider>().refreshUnreadNotifications();
      showAdminSnack(context, 'All notifications marked as read.');
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['isRead'] == true) return;
    final id = item['_id']?.toString();
    if (id == null) return;
    try {
      await AdminDashboardService.markNotificationRead(id);
      if (!mounted) return;
      setState(() {
        final idx = _items.indexWhere((e) => e['_id']?.toString() == id);
        if (idx >= 0) _items[idx] = {..._items[idx], 'isRead': true};
      });
      context.read<AdminAuthProvider>().refreshUnreadNotifications();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasUnread = _items.any((n) => n['isRead'] != true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryWidget(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? const EmptyStateWidget(
                      icon: Icons.notifications_none_rounded,
                      title: 'All Caught Up',
                      subtitle: 'Join requests, payments, and system alerts will show up here.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final n = _items[i];
                          final unread = n['isRead'] != true;
                          return InkWell(
                            onTap: () => _markRead(n),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: unread
                                    ? (isDark
                                        ? AppColors.primary.withValues(alpha: 0.16)
                                        : AppColors.primarySoft)
                                    : (isDark ? const Color(0xFF222240) : Colors.white),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: unread
                                      ? AppColors.primary.withValues(alpha: 0.3)
                                      : (isDark ? Colors.white10 : AppColors.cardBorder),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: unread
                                        ? AppColors.primary
                                        : Colors.grey.withValues(alpha: 0.2),
                                    child: Icon(
                                      Icons.notifications_rounded,
                                      size: 18,
                                      color: unread ? Colors.white : Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          n['title']?.toString() ?? 'Alert',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: isDark ? Colors.white : AppColors.navy,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          n['message']?.toString() ?? '',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: isDark ? Colors.white70 : AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          formatDateTimeShort(n['createdAt']),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: isDark ? Colors.white38 : Colors.grey.shade500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (unread)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      margin: const EdgeInsets.only(top: 6),
                                      decoration: const BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

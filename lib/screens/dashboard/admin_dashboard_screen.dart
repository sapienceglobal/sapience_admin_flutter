import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_auth_provider.dart';
import '../../services/admin_dashboard_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';
import '../common/notifications_screen.dart';
import 'detailed_stats_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final void Function(int tab, {int subTab}) onNavigate;

  const AdminDashboardScreen({super.key, required this.onNavigate});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _stats;
  bool _showYearly = false;
  String _chartMetric = 'enrollments'; // enrollments | completions | revenue

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      if (_stats == null) _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AdminAuthProvider>();
      final results = await Future.wait([
        AdminDashboardService.getStats(),
        auth.refreshInstitute(),
        auth.refreshUnreadNotifications(),
      ]);
      final statsRes = results[0] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _stats = statsRes['stats'] as Map<String, dynamic>? ?? {};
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

  String _formatTrend(dynamic val) {
    if (val == null) return 'New';
    final n = (val is num) ? val.toDouble() : double.tryParse(val.toString()) ?? 0;
    return '${n >= 0 ? '+' : '-'}${n.abs().toStringAsFixed(0)}%';
  }

  int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  double _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AdminAuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final institute = auth.institute ?? {};
    final features = (institute['features'] as Map?)?.cast<String, dynamic>() ?? {};
    final subdomain = institute['subdomain']?.toString() ?? '';
    final planName = institute['subscriptionPlan']?.toString() ?? 'Free';

    return Scaffold(
      body: SapienceBackground(
        child: SafeArea(
          child: _loading && _stats == null
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _stats == null
                  ? ErrorRetryWidget(message: _error!, onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                        children: [
                          _buildHeader(auth, isDark),
                          const SizedBox(height: 14),
                          _buildHeroBanner(auth, subdomain, planName, features),
                          const SizedBox(height: 16),
                          _buildKpiGrid(),
                          const SizedBox(height: 14),
                          _buildQuickActions(),
                          const SizedBox(height: 14),
                          _buildFeeSummaryCard(isDark),
                          const SizedBox(height: 14),
                          _buildPendingAlertsCard(isDark),
                          const SizedBox(height: 14),
                          _buildPerformanceChartCard(isDark),
                          const SizedBox(height: 14),
                          _buildBatchOverviewCard(isDark),
                          const SizedBox(height: 14),
                          _buildUpcomingCard(isDark),
                          const SizedBox(height: 14),
                          _buildRecentActivityCard(isDark),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildHeader(AdminAuthProvider auth, bool isDark) {
    return Row(
      children: [
        AdminAvatar(
          name: auth.adminName,
          imageUrl: auth.user?['profileImage']?.toString(),
          radius: 21,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, ${auth.adminName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.navy,
                ),
              ),
              Text(
                auth.instituteName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white60 : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        SapienceBellButton(
          unreadCount: auth.unreadNotifications,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBanner(
    AdminAuthProvider auth,
    String subdomain,
    String planName,
    Map<String, dynamic> features,
  ) {
    final totalStudents = _asInt(_stats?['totalStudents']);
    final totalTutors = _asInt(_stats?['totalTutors']);
    final combinedUsers = totalStudents + totalTutors;
    final maxTotalUsers = _asInt(features['maxTotalUsers'] ?? -1);
    final maxStudents = _asInt(features['maxStudents'] ?? 50);
    final maxTutors = _asInt(features['maxTutors'] ?? 5);

    return SapienceNavyWaveBanner(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      auth.instituteName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    if (subdomain.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '$subdomain.sapienceglobal.com',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  planName,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFDE68A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (maxTotalUsers > 0) ...[
            AdminQuotaBar(
              label: 'Combined User Quota (Students + Tutors)',
              current: combinedUsers,
              max: maxTotalUsers,
              color: const Color(0xFF34D399),
              onDark: true,
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: AdminQuotaBar(
                  label: 'Students',
                  current: totalStudents,
                  max: maxStudents,
                  color: const Color(0xFF60A5FA),
                  onDark: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AdminQuotaBar(
                  label: 'Tutors',
                  current: totalTutors,
                  max: maxTutors,
                  color: const Color(0xFFA78BFA),
                  onDark: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid() {
    final trends = (_stats?['trends'] as Map?)?.cast<String, dynamic>() ?? {};
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.32,
      children: [
        AdminKpiCard(
          icon: Icons.groups_rounded,
          label: 'Total Students',
          value: '${_asInt(_stats?['totalStudents'])}',
          badge: _formatTrend(trends['students']),
          accentColor: AppColors.primary,
          onTap: () => widget.onNavigate(1, subTab: 0),
        ),
        AdminKpiCard(
          icon: Icons.school_rounded,
          label: 'Total Tutors',
          value: '${_asInt(_stats?['totalTutors'])}',
          badge: _formatTrend(trends['tutors']),
          accentColor: const Color(0xFF0E7C4A),
          onTap: () => widget.onNavigate(1, subTab: 1),
        ),
        AdminKpiCard(
          icon: Icons.layers_rounded,
          label: 'Total Courses',
          value: '${_asInt(_stats?['totalCourses'])}',
          badge: _formatTrend(trends['courses']),
          accentColor: const Color(0xFFD97706),
          badgeColor: const Color(0xFFD97706),
          onTap: () => widget.onNavigate(2, subTab: 0),
        ),
        AdminKpiCard(
          icon: Icons.view_timeline_rounded,
          label: 'Active Batches',
          value: '${_asInt(_stats?['activeBatches'])}',
          badge: 'Running',
          accentColor: const Color(0xFF7C3AED),
          badgeColor: const Color(0xFF7C3AED),
          onTap: () => widget.onNavigate(2, subTab: 1),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      (icon: Icons.person_add_alt_1_rounded, label: 'Students', tab: 1, sub: 0, color: AppColors.primary),
      (icon: Icons.co_present_rounded, label: 'Tutors', tab: 1, sub: 1, color: const Color(0xFF0E7C4A)),
      (icon: Icons.mail_outline_rounded, label: 'Invites', tab: 1, sub: 2, color: const Color(0xFF0284C7)),
      (icon: Icons.add_box_outlined, label: 'Courses', tab: 2, sub: 0, color: const Color(0xFFD97706)),
      (icon: Icons.receipt_long_rounded, label: 'Issue Fee', tab: 3, sub: 0, color: const Color(0xFF7C3AED)),
    ];
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final a = actions[i];
          return InkWell(
            onTap: () => widget.onNavigate(a.tab, subTab: a.sub),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 78,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                color: a.color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: a.color.withValues(alpha: 0.18)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(a.icon, color: a.color, size: 22),
                  const SizedBox(height: 5),
                  Text(
                    a.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: a.color,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeeSummaryCard(bool isDark) {
    final fee = (_stats?['feeCollection'] as Map?)?.cast<String, dynamic>() ?? {};
    final collected = _asDouble(fee['collected']);
    final pending = _asDouble(fee['pending']);
    final pct = _asInt(fee['percentage']).clamp(0, 100);
    final totalRevenue = _asDouble(_stats?['totalRevenue']);

    return SapienceCard(
      onTap: () => widget.onNavigate(3, subTab: 0),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Fee Collection (This Month)',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.navy,
                ),
              ),
              const Spacer(),
              Text(
                '$pct%',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0E7C4A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SapienceProgressBar(value: pct / 100.0),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _miniMoney('Collected', formatInr(collected), const Color(0xFF0E7C4A))),
              Expanded(child: _miniMoney('Pending', formatInr(pending), const Color(0xFFD97706))),
              Expanded(child: _miniMoney('All-Time', formatInr(totalRevenue), AppColors.primary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniMoney(String label, String val, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(val, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }

  Widget _buildPendingAlertsCard(bool isDark) {
    final pending = (_stats?['pendingApprovals'] as Map?)?.cast<String, dynamic>() ?? {};
    final pInst = _asInt(pending['instructors']);
    final pStud = _asInt(pending['students']);
    final pCourses = _asInt(pending['courses']);
    final atRisk = _asInt(_stats?['atRiskStudentsCount']);

    return SapienceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Action Center',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _actionChip('Pending Tutors', pInst, const Color(0xFF0E7C4A), () => widget.onNavigate(1, subTab: 1)),
              _actionChip('Pending Students', pStud, AppColors.primary, () => widget.onNavigate(1, subTab: 0)),
              _actionChip('Draft Courses', pCourses, const Color(0xFFD97706), () => widget.onNavigate(2, subTab: 0)),
              _actionChip('At-Risk Learners', atRisk, const Color(0xFFC62828), () => widget.onNavigate(1, subTab: 0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionChip(String label, int count, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceChartCard(bool isDark) {
    final stats = _stats;
    final dynamic rawVal = stats == null
        ? null
        : stats[_showYearly ? 'yearlyData' : 'monthlyData'];
    final rawList = rawVal is List ? rawVal : const [];
    final data = rawList.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

    double maxY = 5;
    for (final item in data) {
      final v = _asDouble(item[_chartMetric]);
      if (v > maxY) maxY = v;
    }
    maxY = maxY * 1.25;

    return SapienceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Performance Analytics',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.navy,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DetailedStatsScreen()),
                ),
                child: const Text('Detailed →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          Row(
            children: [
              ChoiceChip(
                label: const Text('4 Weeks'),
                selected: !_showYearly,
                onSelected: (_) => setState(() => _showYearly = false),
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: const Text('6 Months'),
                selected: _showYearly,
                onSelected: (_) => setState(() => _showYearly = true),
                visualDensity: VisualDensity.compact,
              ),
              const Spacer(),
              DropdownButton<String>(
                value: _chartMetric,
                underline: const SizedBox.shrink(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppColors.navy,
                ),
                items: const [
                  DropdownMenuItem(value: 'enrollments', child: Text('Enrollments')),
                  DropdownMenuItem(value: 'completions', child: Text('Completions')),
                  DropdownMenuItem(value: 'revenue', child: Text('Revenue')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _chartMetric = v);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 185,
            child: data.isEmpty
                ? const Center(child: Text('No chart data yet', style: TextStyle(fontSize: 12, color: Colors.grey)))
                : BarChart(
                    BarChartData(
                      maxY: maxY,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: maxY > 0 ? maxY / 4 : 1,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: isDark ? Colors.white10 : AppColors.cardBorder,
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 38,
                            getTitlesWidget: (v, _) => Text(
                              v >= 1000 ? '${(v / 1000).toStringAsFixed(0)}k' : v.toInt().toString(),
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (idx, _) {
                              final i = idx.toInt();
                              if (i < 0 || i >= data.length) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  data[i]['name']?.toString() ?? '',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (int i = 0; i < data.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: _asDouble(data[i][_chartMetric]),
                                width: 18,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                color: _chartMetric == 'revenue'
                                    ? const Color(0xFF0E7C4A)
                                    : _chartMetric == 'completions'
                                        ? const Color(0xFF7C3AED)
                                        : AppColors.primary,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchOverviewCard(bool isDark) {
    final list = (_stats?['batchOverview'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (list.isEmpty) return const SizedBox.shrink();

    return SapienceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Batch Overview',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.navy,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => widget.onNavigate(2, subTab: 1),
                child: const Text('View All', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          for (final b in list) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    b['name']?.toString() ?? 'Batch',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.navy,
                    ),
                  ),
                ),
                Text(
                  '${_asInt(b['students'])} students',
                  style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                ),
                const SizedBox(width: 8),
                AdminStatusPill(status: b['status']?.toString() ?? 'active'),
              ],
            ),
            const SizedBox(height: 5),
            SapienceProgressBar(value: (_asInt(b['progress']).clamp(0, 100)) / 100.0),
          ],
        ],
      ),
    );
  }

  Widget _buildUpcomingCard(bool isDark) {
    final classes = (_stats?['upcomingClasses'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final exams = (_stats?['upcomingExams'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (classes.isEmpty && exams.isEmpty) return const SizedBox.shrink();

    return SapienceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upcoming Schedule',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          for (final c in classes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primarySoft,
                child: Icon(Icons.videocam_rounded, size: 17, color: AppColors.primary),
              ),
              title: Text(c['title']?.toString() ?? 'Class', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              subtitle: Text('${c['date'] ?? ''} · ${c['time'] ?? ''}', style: const TextStyle(fontSize: 11.5)),
              trailing: (c['status']?.toString().isNotEmpty ?? false)
                  ? AdminStatusPill(status: c['status'].toString())
                  : null,
            ),
          for (final e in exams)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFFFF7ED),
                child: const Icon(Icons.assignment_rounded, size: 17, color: Color(0xFFD97706)),
              ),
              title: Text(e['title']?.toString() ?? 'Exam', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              subtitle: Text('${e['date'] ?? ''} · ${e['time'] ?? ''}', style: const TextStyle(fontSize: 11.5)),
              trailing: AdminStatusPill(status: e['status']?.toString() ?? 'upcoming'),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentActivityCard(bool isDark) {
    final acts = (_stats?['recentActivity'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (acts.isEmpty) return const SizedBox.shrink();

    return SapienceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Activity',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          for (final a in acts)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: AdminAvatar(
                name: a['userName']?.toString() ?? 'U',
                imageUrl: a['userAvatar']?.toString(),
                radius: 17,
                color: a['icon'] == 'payment' ? const Color(0xFF0E7C4A) : AppColors.primary,
              ),
              title: Text(a['text']?.toString() ?? '', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              subtitle: Text(a['time']?.toString() ?? '', style: const TextStyle(fontSize: 11)),
            ),
        ],
      ),
    );
  }
}

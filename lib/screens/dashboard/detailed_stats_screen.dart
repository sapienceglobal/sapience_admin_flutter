import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../services/admin_dashboard_service.dart';
import '../../utils/constants.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class DetailedStatsScreen extends StatefulWidget {
  const DetailedStatsScreen({super.key});

  @override
  State<DetailedStatsScreen> createState() => _DetailedStatsScreenState();
}

class _DetailedStatsScreenState extends State<DetailedStatsScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _charts = {};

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
      final res = await AdminDashboardService.getDetailedStats();
      if (!mounted) return;
      setState(() {
        _charts = (res['charts'] as Map?)?.cast<String, dynamic>() ?? {};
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userGrowth = (_charts['userGrowth'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final userDist = (_charts['userDistribution'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final courseCats = (_charts['courseCategories'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Detailed Analytics')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryWidget(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      SapienceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'User Growth (Last 6 Months)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 200,
                              child: userGrowth.isEmpty
                                  ? const Center(child: Text('No growth data yet'))
                                  : BarChart(
                                      BarChartData(
                                        gridData: const FlGridData(show: true, drawVerticalLine: false),
                                        borderData: FlBorderData(show: false),
                                        titlesData: FlTitlesData(
                                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                          bottomTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: true,
                                              getTitlesWidget: (v, _) {
                                                final i = v.toInt();
                                                if (i < 0 || i >= userGrowth.length) return const SizedBox.shrink();
                                                final id = userGrowth[i]['_id']?.toString() ?? '';
                                                return Padding(
                                                  padding: const EdgeInsets.only(top: 6),
                                                  child: Text(
                                                    id.length >= 7 ? id.substring(5) : id,
                                                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                        barGroups: [
                                          for (int i = 0; i < userGrowth.length; i++)
                                            BarChartGroupData(
                                              x: i,
                                              barRods: [
                                                BarChartRodData(
                                                  toY: (userGrowth[i]['count'] as num?)?.toDouble() ?? 0,
                                                  width: 22,
                                                  color: AppColors.primary,
                                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SapienceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'User Role Distribution',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (userDist.isEmpty)
                              const Center(child: Text('No role distribution data'))
                            else
                              SizedBox(
                                height: 190,
                                child: PieChart(
                                  PieChartData(
                                    sectionsSpace: 3,
                                    centerSpaceRadius: 42,
                                    sections: userDist.map((item) {
                                      final role = item['_id']?.toString() ?? 'other';
                                      final count = (item['count'] as num?)?.toDouble() ?? 0;
                                      final color = role == 'student'
                                          ? AppColors.primary
                                          : role == 'tutor'
                                              ? const Color(0xFF0E7C4A)
                                              : const Color(0xFFD97706);
                                      return PieChartSectionData(
                                        value: count,
                                        color: color,
                                        radius: 52,
                                        title: '${role.toUpperCase()}\n${count.toInt()}',
                                        titleStyle: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SapienceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Top Course Categories',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (courseCats.isEmpty)
                              const Text('No course category stats yet.', style: TextStyle(color: Colors.grey))
                            else
                              for (final cat in courseCats)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          cat['_id']?.toString() ?? 'Uncategorized',
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      Text(
                                        '${cat['count'] ?? 0} courses',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

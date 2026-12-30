import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class EarningsTab extends StatefulWidget {
  const EarningsTab({super.key});

  @override
  State<EarningsTab> createState() => _EarningsTabState();
}

class _EarningsTabState extends State<EarningsTab> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _financials = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      if (_financials.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final res = await AdminOperationsService.getEarnings();
      if (!mounted) return;
      setState(() {
        _financials = (res['financials'] as Map?)?.cast<String, dynamic>() ?? {};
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
    final total = (_financials['totalRevenue'] as num?)?.toDouble() ?? 0;
    final chart = ((_financials['revenueChart'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final txns = ((_financials['recentTransactions'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? ErrorRetryWidget(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
                  children: [
                    SapienceNavyWaveBanner(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Course Enrollment Revenue',
                            style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.78)),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            formatInr(total),
                            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white),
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
                          const Text('Monthly Revenue (Last 6 Months)', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 190,
                            child: chart.isEmpty
                                ? const Center(child: Text('No monthly revenue data yet.', style: TextStyle(color: Colors.grey)))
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
                                              if (i < 0 || i >= chart.length) return const SizedBox.shrink();
                                              final label = chart[i]['name']?.toString() ?? '';
                                              return Padding(
                                                padding: const EdgeInsets.only(top: 6),
                                                child: Text(
                                                  label.length >= 7 ? label.substring(5) : label,
                                                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                      barGroups: [
                                        for (int i = 0; i < chart.length; i++)
                                          BarChartGroupData(
                                            x: i,
                                            barRods: [
                                              BarChartRodData(
                                                toY: (chart[i]['revenue'] as num?)?.toDouble() ?? 0,
                                                width: 22,
                                                color: const Color(0xFF0E7C4A),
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
                    const Text('Recent Transactions', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    if (txns.isEmpty)
                      const SapienceCard(
                        padding: EdgeInsets.all(18),
                        child: Center(child: Text('No transactions recorded yet.', style: TextStyle(color: Colors.grey))),
                      )
                    else
                      for (final t in txns) ...[
                        SapienceCard(
                          padding: const EdgeInsets.all(13),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                radius: 18,
                                backgroundColor: Color(0xFFECFDF5),
                                child: Icon(Icons.south_west_rounded, size: 17, color: Color(0xFF0E7C4A)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t['student']?.toString() ?? 'Student', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                                    Text('${t['course'] ?? ''} · ${formatDateShort(t['date'])}', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                                  ],
                                ),
                              ),
                              Text(formatInr(t['amount'] as num?), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0E7C4A))),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              );
  }
}

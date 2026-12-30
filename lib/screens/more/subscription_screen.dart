import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/api_config.dart';
import '../../providers/admin_auth_provider.dart';
import '../../services/admin_dashboard_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _stats = {};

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
      final auth = context.read<AdminAuthProvider>();
      final results = await Future.wait([
        auth.refreshInstitute(),
        AdminDashboardService.getStats().catchError((_) => <String, dynamic>{}),
      ]);
      final sRes = results[1] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _stats = (sRes['stats'] as Map?)?.cast<String, dynamic>() ?? {};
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

  Future<void> _openWebBilling() async {
    final uri = Uri.parse('${ApiConfig.webUrl}/admin/subscription');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  int _int(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    final inst = context.watch<AdminAuthProvider>().institute ?? {};
    final features = (inst['features'] as Map?)?.cast<String, dynamic>() ?? {};
    final planName = inst['subscriptionPlan']?.toString() ?? 'Free';
    final expiresAt = inst['subscriptionExpiresAt'];
    final totalStudents = _int(_stats['totalStudents']);
    final totalTutors = _int(_stats['totalTutors']);
    final maxTotalUsers = _int(features['maxTotalUsers'], -1);

    final featureFlags = [
      (label: 'HLS Video Streaming', enabled: features['hlsStreaming'] == true),
      (label: 'Custom Branding', enabled: features['customBranding'] == true),
      (label: 'Zoom Integration', enabled: features['zoomIntegration'] == true),
      (label: 'AI Assistant', enabled: features['aiAssistant'] == true),
      (label: 'AI Assessment', enabled: features['aiAssessment'] == true),
      (label: 'AI Intelligence', enabled: features['aiIntelligence'] == true),
      (label: 'Advanced Analytics', enabled: features['advancedAnalytics'] == true),
      (label: 'Custom Domain', enabled: features['customDomain'] == true),
      (label: 'API Access', enabled: features['apiAccess'] == true),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Subscription & Quotas')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryWidget(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      SapienceNavyWaveBanner(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CURRENT PLAN',
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: Colors.white.withValues(alpha: 0.72)),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              planName,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              expiresAt == null ? 'No expiration (Active)' : 'Renews / Expires: ${formatDateShort(expiresAt)}',
                              style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.8)),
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
                            const Text('Resource Usage', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 14),
                            if (maxTotalUsers > 0) ...[
                              AdminQuotaBar(
                                label: 'Combined Users (Students + Tutors)',
                                current: totalStudents + totalTutors,
                                max: maxTotalUsers,
                                color: const Color(0xFF0E7C4A),
                              ),
                              const SizedBox(height: 12),
                            ],
                            AdminQuotaBar(
                              label: 'Students',
                              current: totalStudents,
                              max: _int(features['maxStudents'], 50),
                            ),
                            const SizedBox(height: 12),
                            AdminQuotaBar(
                              label: 'Tutors',
                              current: totalTutors,
                              max: _int(features['maxTutors'], 5),
                              color: const Color(0xFF7C3AED),
                            ),
                            const SizedBox(height: 12),
                            AdminQuotaBar(
                              label: 'AI Credits (Monthly)',
                              current: _int(inst['aiUsageCount']),
                              max: _int(inst['aiUsageQuota'], _int(features['aiCreditsPerMonth'])),
                              color: const Color(0xFFD97706),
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
                            const Text('Plan Features', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 10),
                            for (final f in featureFlags)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  children: [
                                    Icon(
                                      f.enabled ? Icons.check_circle_rounded : Icons.cancel_outlined,
                                      size: 18,
                                      color: f.enabled ? const Color(0xFF0E7C4A) : Colors.grey,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        f.label,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: f.enabled ? null : Colors.grey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: _openWebBilling,
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('Manage Subscription on Web'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Plan upgrades and billing invoices are managed securely via the web portal.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
    );
  }
}

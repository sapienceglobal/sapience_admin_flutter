import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/sapience_ui.dart';
import 'admin_profile_screen.dart';
import 'institute_settings_screen.dart';
import 'security_logs_screen.dart';
import 'subscription_screen.dart';
import 'zoom_config_screen.dart';

class MoreHubScreen extends StatelessWidget {
  const MoreHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AdminAuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final isDark = theme.isDark;

    return Scaffold(
      body: SapienceBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
            children: [
              Text(
                'Settings & System',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.navy,
                  letterSpacing: -0.35,
                ),
              ),
              const SizedBox(height: 14),
              SapienceCard(
                padding: const EdgeInsets.all(16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminProfileScreen()),
                ),
                child: Row(
                  children: [
                    AdminAvatar(
                      name: auth.adminName,
                      imageUrl: auth.user?['profileImage']?.toString(),
                      radius: 26,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auth.adminName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : AppColors.navy,
                            ),
                          ),
                          Text(auth.adminEmail, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 4),
                          AdminStatusPill(
                            status: 'active',
                            label: auth.instituteName,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SapienceCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _navTile(
                      context,
                      icon: Icons.tune_rounded,
                      color: AppColors.primary,
                      title: 'Institute Settings',
                      subtitle: 'Profile, branding, invites & auto-approval rules',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const InstituteSettingsScreen()),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _navTile(
                      context,
                      icon: Icons.workspace_premium_rounded,
                      color: const Color(0xFFD97706),
                      title: 'Subscription & Quotas',
                      subtitle: 'View plan limits, AI credits & usage',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _navTile(
                      context,
                      icon: Icons.videocam_outlined,
                      color: const Color(0xFF0284C7),
                      title: 'Zoom Configuration',
                      subtitle: 'Live class integration credentials',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ZoomConfigScreen()),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _navTile(
                      context,
                      icon: Icons.security_rounded,
                      color: const Color(0xFF0E7C4A),
                      title: 'Security & Activity Logs',
                      subtitle: 'Audit logs & active login sessions',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SecurityLogsScreen()),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _navTile(
                      context,
                      icon: Icons.person_outline_rounded,
                      color: const Color(0xFF7C3AED),
                      title: 'My Profile & 2FA',
                      subtitle: 'Account details, password & deletion',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AdminProfileScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SapienceCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  value: isDark,
                  onChanged: (_) => theme.toggleTheme(),
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showAdminConfirmDialog(
                    context,
                    title: 'Sign Out',
                    message: 'Sign out of Sapience LMS Admin?',
                    confirmLabel: 'Sign Out',
                    destructive: true,
                  );
                  if (ok && context.mounted) {
                    await auth.logout();
                  }
                },
                icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                label: const Text('Sign Out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text(
                  'Sapience LMS Admin · v1.0.0',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey),
    );
  }
}

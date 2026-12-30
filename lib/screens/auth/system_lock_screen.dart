import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_auth_provider.dart';
import '../../utils/constants.dart';

class SystemLockScreen extends StatelessWidget {
  const SystemLockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AdminAuthProvider>();
    final isMaintenance = auth.isMaintenanceMode;
    final isBlocked = auth.isAccountBlocked;

    final IconData icon = isMaintenance
        ? Icons.build_rounded
        : isBlocked
            ? Icons.block_rounded
            : Icons.pause_circle_outline_rounded;
    final Color accent = isMaintenance
        ? const Color(0xFFF59E0B)
        : const Color(0xFFEF4444);
    final String title = isMaintenance
        ? 'Under Maintenance'
        : isBlocked
            ? 'Account Blocked'
            : 'Institute Suspended';
    final String fallbackMessage = isMaintenance
        ? 'The platform is currently undergoing scheduled maintenance. Please check back shortly.'
        : isBlocked
            ? 'Your administrator account has been blocked. Contact platform support for assistance.'
            : 'Your institute workspace is currently suspended. Contact Sapience support to restore access.';

    return Scaffold(
      backgroundColor: AppColors.navyBannerStart,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.16),
                        border: Border.all(color: accent.withValues(alpha: 0.4)),
                      ),
                      child: Icon(icon, size: 36, color: accent),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      auth.lockMessage.isNotEmpty ? auth.lockMessage : fallbackMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => auth.clearLockAndRetry(),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Retry Status'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => auth.logout(callApi: false),
                        icon: const Icon(Icons.logout_rounded, size: 18, color: Colors.white70),
                        label: const Text('Sign Out', style: TextStyle(color: Colors.white)),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

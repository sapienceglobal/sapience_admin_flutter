import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/api_config.dart';
import '../../providers/admin_auth_provider.dart';
import '../../services/admin_operations_service.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/sapience_ui.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _saving = false;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AdminAuthProvider>().user;
    _nameCtrl.text = user?['name']?.toString() ?? '';
    _phoneCtrl.text = user?['phone']?.toString() ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    try {
      await AdminOperationsService.updateProfile({
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
      });
      if (!mounted) return;
      context.read<AdminAuthProvider>().updateLocalUser({
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
      });
      showAdminSnack(context, 'Profile updated.');
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    setState(() => _uploading = true);
    try {
      final res = await ApiService.uploadImage(File(picked.path));
      final url = (res['imageUrl'] ?? res['url'] ?? '').toString();
      if (url.isNotEmpty) {
        await AdminOperationsService.updateProfileImage(
          url,
          cloudinaryId: res['cloudinaryId']?.toString(),
        );
        if (!mounted) return;
        context.read<AdminAuthProvider>().updateLocalUser({'profileImage': url});
        showAdminSnack(context, 'Profile photo updated.');
      }
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _openChangePasswordSheet() {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    bool saving = false;

    showAdminSheet(
      context,
      title: 'Change Password',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: curCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Current Password')),
            const SizedBox(height: 12),
            TextField(controller: newCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'New Password (min 6 chars)')),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (curCtrl.text.isEmpty || newCtrl.text.length < 6) {
                        showAdminSnack(ctx, 'Enter current password and a 6+ character new password.', isError: true);
                        return;
                      }
                      setSheetState(() => saving = true);
                      try {
                        await AdminOperationsService.changePassword(
                          currentPassword: curCtrl.text,
                          newPassword: newCtrl.text,
                        );
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!mounted) return;
                        showAdminSnack(context, 'Password updated successfully.');
                      } catch (e) {
                        setSheetState(() => saving = false);
                        if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                      }
                    },
              child: const Text('Update Password'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle2FA(bool currentlyEnabled) async {
    if (currentlyEnabled) {
      final passCtrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Disable 2FA'),
          content: TextField(
            controller: passCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Enter Password to Confirm'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Disable'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      try {
        await AdminOperationsService.disable2FA(password: passCtrl.text);
        if (!mounted) return;
        context.read<AdminAuthProvider>().updateLocalUser({'twoFactorEnabled': false});
        showAdminSnack(context, 'Two-factor authentication disabled.');
      } catch (e) {
        if (mounted) showAdminSnack(context, e.toString(), isError: true);
      }
      return;
    }

    try {
      final res = await AdminOperationsService.enable2FA();
      final secret = (res['secret'] ?? res['manualEntryKey'] ?? '').toString();
      if (!mounted) return;
      final codeCtrl = TextEditingController();
      final verified = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Enable 2FA'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add this secret key to your Authenticator app, then enter the 6-digit code:', style: TextStyle(fontSize: 12.5)),
              const SizedBox(height: 8),
              SelectableText(
                secret,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: codeCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: '6-digit TOTP Code', counterText: ''),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Verify')),
          ],
        ),
      );
      if (verified != true) return;
      await AdminOperationsService.verify2FA(codeCtrl.text.trim());
      if (!mounted) return;
      context.read<AdminAuthProvider>().updateLocalUser({'twoFactorEnabled': true});
      showAdminSnack(context, 'Two-factor authentication enabled!');
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  void _openDeleteAccountDialog() {
    final passCtrl = TextEditingController();
    bool deleting = false;

    showAdminSheet(
      context,
      title: 'Delete Account',
      subtitle: 'Permanently delete your administrator account. This cannot be undone.',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: const Text(
                'Deleting your account removes your personal profile and login access permanently.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF991B1B)),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm Password'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: deleting
                  ? null
                  : () async {
                      if (passCtrl.text.isEmpty) {
                        showAdminSnack(ctx, 'Enter your password to confirm.', isError: true);
                        return;
                      }
                      setSheetState(() => deleting = true);
                      try {
                        await AdminOperationsService.deleteAccount(passCtrl.text);
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (mounted) await context.read<AdminAuthProvider>().logout(callApi: false);
                      } catch (e) {
                        setSheetState(() => deleting = false);
                        if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                      }
                    },
              child: Text(deleting ? 'Deleting...' : 'Permanently Delete Account'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse('${ApiConfig.webUrl}/delete-account'),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('Or submit deletion request on web'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AdminAuthProvider>();
    final twoFaEnabled = auth.user?['twoFactorEnabled'] == true;

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile & Security')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SapienceCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Stack(
                  children: [
                    AdminAvatar(
                      name: auth.adminName,
                      imageUrl: auth.user?['profileImage']?.toString(),
                      radius: 40,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: InkWell(
                        onTap: _uploading ? null : _changePhoto,
                        child: CircleAvatar(
                          radius: 15,
                          backgroundColor: AppColors.primary,
                          child: _uploading
                              ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.camera_alt_rounded, size: 15, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(auth.adminEmail, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 16),
                TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 12),
                TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number')),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _saveProfile,
                    child: Text(_saving ? 'Saving...' : 'Save Profile'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SapienceCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_reset_rounded, color: AppColors.primary),
                  title: const Text('Change Password', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _openChangePasswordSheet,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.verified_user_rounded,
                    color: twoFaEnabled ? const Color(0xFF0E7C4A) : Colors.grey,
                  ),
                  title: const Text('Two-Factor Authentication', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  subtitle: Text(twoFaEnabled ? 'Enabled' : 'Not enabled', style: const TextStyle(fontSize: 12)),
                  trailing: Switch(
                    value: twoFaEnabled,
                    onChanged: (_) => _toggle2FA(twoFaEnabled),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: AppColors.error),
                  title: const Text('Delete Account', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.error)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.error),
                  onTap: _openDeleteAccountDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

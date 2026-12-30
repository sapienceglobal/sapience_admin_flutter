import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class ZoomConfigScreen extends StatefulWidget {
  const ZoomConfigScreen({super.key});

  @override
  State<ZoomConfigScreen> createState() => _ZoomConfigScreenState();
}

class _ZoomConfigScreenState extends State<ZoomConfigScreen> {
  final _accountIdCtrl = TextEditingController();
  final _clientIdCtrl = TextEditingController();
  final _clientSecretCtrl = TextEditingController();
  bool _isEnabled = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _accountIdCtrl.dispose();
    _clientIdCtrl.dispose();
    _clientSecretCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await AdminOperationsService.getZoomConfig();
      final cfg = (res['config'] as Map?)?.cast<String, dynamic>() ?? {};
      if (!mounted) return;
      setState(() {
        _accountIdCtrl.text = cfg['accountId']?.toString() ?? '';
        _clientIdCtrl.text = cfg['clientId']?.toString() ?? '';
        _clientSecretCtrl.text = cfg['clientSecret']?.toString() ?? '';
        _isEnabled = cfg['isEnabled'] == true;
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

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await AdminOperationsService.updateZoomConfig({
        'accountId': _accountIdCtrl.text.trim(),
        'clientId': _clientIdCtrl.text.trim(),
        'clientSecret': _clientSecretCtrl.text.trim(),
        'isEnabled': _isEnabled,
      });
      if (mounted) showAdminSnack(context, 'Zoom configuration saved.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zoom Configuration')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryWidget(message: _error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SapienceCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Enable Zoom Integration', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Use Server-to-Server OAuth credentials for live classes.', style: TextStyle(fontSize: 12)),
                            value: _isEnabled,
                            onChanged: (v) => setState(() => _isEnabled = v),
                          ),
                          const Divider(height: 20),
                          TextField(
                            controller: _accountIdCtrl,
                            decoration: const InputDecoration(labelText: 'Zoom Account ID'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _clientIdCtrl,
                            decoration: const InputDecoration(labelText: 'Zoom Client ID'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _clientSecretCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Zoom Client Secret',
                              helperText: 'Leave masked value untouched to keep existing secret.',
                            ),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _saving ? null : _save,
                            icon: const Icon(Icons.save_rounded, size: 18),
                            label: Text(_saving ? 'Saving...' : 'Save Configuration'),
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_auth_provider.dart';
import '../../services/admin_dashboard_service.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class InstituteSettingsScreen extends StatefulWidget {
  const InstituteSettingsScreen({super.key});

  @override
  State<InstituteSettingsScreen> createState() => _InstituteSettingsScreenState();
}

class _InstituteSettingsScreenState extends State<InstituteSettingsScreen> {
  int _tab = 0;
  bool _loading = true;
  bool _saving = false;
  bool _uploadingLogo = false;
  String? _error;

  // General
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _logoCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();
  String _defaultLanguage = 'English';

  // Theme & Branding
  bool _useGlobalTheme = false;
  bool _allowInstituteBranding = true;
  bool _enforceGlobalTheme = false;
  Map<String, dynamic> _studentTheme = {};
  Map<String, dynamic> _tutorTheme = {};
  Map<String, dynamic>? _globalTheme;

  // Access & Rules
  bool _isListedInSearch = true;
  bool _acceptSelfJoinRequests = true;
  bool _acceptTutorRequests = true;
  bool _allowInvites = true;
  bool _autoApproveCourses = false;
  bool _autoApproveTutors = false;

  // Read-only global info
  bool _globalAllowReg = true;
  num _globalCommission = 10;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _logoCtrl.dispose();
    _cityCtrl.dispose();
    _taglineCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        AdminDashboardService.getMyInstitute(),
        AdminDashboardService.getAdminSettings().catchError((_) => <String, dynamic>{}),
        AdminDashboardService.getGlobalTheme().catchError((_) => <String, dynamic>{}),
      ]);
      final inst = (results[0]['institute'] as Map?)?.cast<String, dynamic>() ?? {};
      final disc = (inst['discovery'] as Map?)?.cast<String, dynamic>() ?? {};
      final instSet = (inst['instituteSettings'] as Map?)?.cast<String, dynamic>() ?? {};
      final themeSet = (inst['themeSettings'] as Map?)?.cast<String, dynamic>() ?? {};
      final meta = (results[1]['globalMeta'] as Map?)?.cast<String, dynamic>() ?? {};
      final gt = (results[2]['theme'] as Map?)?.cast<String, dynamic>() ?? {};

      if (!mounted) return;
      setState(() {
        _nameCtrl.text = inst['name']?.toString() ?? '';
        _emailCtrl.text = inst['contactEmail']?.toString() ?? '';
        _logoCtrl.text = inst['logo']?.toString() ?? '';
        _cityCtrl.text = disc['city']?.toString() ?? '';
        _taglineCtrl.text = disc['tagline']?.toString() ?? '';
        _phoneCtrl.text = instSet['supportPhone']?.toString() ?? '';
        _defaultLanguage = instSet['defaultLanguage']?.toString() ?? 'English';

        _isListedInSearch = disc['isListedInSearch'] != false;
        _acceptSelfJoinRequests = disc['acceptSelfJoinRequests'] != false;
        _acceptTutorRequests = disc['acceptTutorRequests'] != false;
        _allowInvites = instSet['allowInvites'] != false;
        _autoApproveCourses = instSet['autoApproveCourses'] == true;
        _autoApproveTutors = instSet['autoApproveTutors'] == true;

        _useGlobalTheme = themeSet['useGlobalTheme'] == true;
        _studentTheme = (inst['studentTheme'] as Map?)?.cast<String, dynamic>() ?? {};
        _tutorTheme = (inst['tutorTheme'] as Map?)?.cast<String, dynamic>() ?? {};

        _globalTheme = (gt['globalTheme'] as Map?)?.cast<String, dynamic>();
        _allowInstituteBranding = gt['allowInstituteBranding'] != false;
        _enforceGlobalTheme = gt['enforceGlobalTheme'] == true;

        _globalAllowReg = meta['allowRegistration'] != false;
        _globalCommission = (meta['platformCommission'] as num?) ?? 10;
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

  Future<void> _uploadLogo() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    setState(() => _uploadingLogo = true);
    try {
      final res = await ApiService.uploadImage(File(picked.path));
      final url = (res['imageUrl'] ?? res['url'] ?? res['data']?['url'] ?? '').toString();
      if (url.isNotEmpty) {
        setState(() => _logoCtrl.text = url);
        if (mounted) showAdminSnack(context, 'Logo uploaded. Tap Save to apply.');
      }
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _uploadingLogo = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await AdminDashboardService.updateMyInstitute({
        'name': _nameCtrl.text.trim(),
        'contactEmail': _emailCtrl.text.trim(),
        'logo': _logoCtrl.text.trim(),
        'discovery': {
          'city': _cityCtrl.text.trim(),
          'tagline': _taglineCtrl.text.trim(),
          'isListedInSearch': _isListedInSearch,
          'acceptSelfJoinRequests': _acceptSelfJoinRequests,
          'acceptTutorRequests': _acceptTutorRequests,
        },
        'instituteSettings': {
          'defaultLanguage': _defaultLanguage,
          'supportPhone': _phoneCtrl.text.trim(),
          'allowInvites': _allowInvites,
          'autoApproveCourses': _autoApproveCourses,
          'autoApproveTutors': _autoApproveTutors,
        },
        'themeSettings': {'useGlobalTheme': _useGlobalTheme},
        if (_studentTheme.isNotEmpty) 'studentTheme': _studentTheme,
        if (_tutorTheme.isNotEmpty) 'tutorTheme': _tutorTheme,
      });
      if (!mounted) return;
      await context.read<AdminAuthProvider>().refreshInstitute();
      if (mounted) showAdminSnack(context, 'Institute settings saved.');
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Institute Settings'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              onPressed: _saving || _loading ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_rounded, size: 18),
              label: const Text('Save', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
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
                        tabs: const ['General', 'Branding', 'Access & Rules'],
                        onChanged: (i) => setState(() => _tab = i),
                      ),
                    ),
                    Expanded(
                      child: IndexedStack(
                        index: _tab,
                        children: [
                          _buildGeneralTab(),
                          _buildBrandingTab(),
                          _buildRulesTab(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildGeneralTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SapienceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Institute Profile', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Institute Name')),
              const SizedBox(height: 12),
              TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Contact Email')),
              const SizedBox(height: 12),
              TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Support Phone')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: ['English', 'Hindi', 'Spanish', 'French'].contains(_defaultLanguage) ? _defaultLanguage : 'English',
                decoration: const InputDecoration(labelText: 'Default Language'),
                items: const ['English', 'Hindi', 'Spanish', 'French']
                    .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _defaultLanguage = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: TextField(controller: _logoCtrl, decoration: const InputDecoration(labelText: 'Logo URL'))),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _uploadingLogo || _enforceGlobalTheme || !_allowInstituteBranding ? null : _uploadLogo,
                    icon: _uploadingLogo
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.upload_rounded),
                  ),
                ],
              ),
              if (_logoCtrl.text.trim().startsWith('http')) ...[
                const SizedBox(height: 12),
                Container(
                  height: 70,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Image.network(_logoCtrl.text.trim(), fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined)),
                ),
              ],
              const SizedBox(height: 12),
              TextField(controller: _cityCtrl, decoration: const InputDecoration(labelText: 'City')),
              const SizedBox(height: 12),
              TextField(controller: _taglineCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Institute Tagline')),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBrandingTab() {
    final locked = _enforceGlobalTheme || !_allowInstituteBranding;
    final presets = <({String name, String primary, String sidebar, String accent})>[
      (name: 'Royal Blue', primary: '#1D4ED8', sidebar: '#0B1A45', accent: '#0B5CFF'),
      (name: 'Scholar Violet', primary: '#7C3AED', sidebar: '#2E1065', accent: '#A855F7'),
      (name: 'Emerald Pro', primary: '#059669', sidebar: '#064E3B', accent: '#34D399'),
      (name: 'Slate Minimal', primary: '#334155', sidebar: '#0F172A', accent: '#64748B'),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (locked) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_rounded, color: Color(0xFFC62828)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _enforceGlobalTheme
                        ? 'SuperAdmin has enforced the Global Theme. Institute customization is locked.'
                        : 'Custom branding is disabled by SuperAdmin.',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF991B1B)),
                  ),
                ),
              ],
            ),
          ),
        ],
        SapienceCard(
          padding: const EdgeInsets.all(16),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use Global Theme', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Inherit SuperAdmin default colors for Student & Tutor panels.', style: TextStyle(fontSize: 12)),
            value: _enforceGlobalTheme || _useGlobalTheme,
            onChanged: locked ? null : (v) => setState(() => _useGlobalTheme = v),
          ),
        ),
        if (_globalTheme != null) ...[
          const SizedBox(height: 12),
          SapienceCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded, size: 18, color: Colors.grey),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Global Reference Theme (Read-only)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
                _swatch(_globalTheme!['primaryColor']?.toString()),
                const SizedBox(width: 6),
                _swatch(_globalTheme!['sidebarColor']?.toString()),
                const SizedBox(width: 6),
                _swatch(_globalTheme!['accentColor']?.toString()),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Opacity(
          opacity: (locked || _useGlobalTheme) ? 0.5 : 1,
          child: IgnorePointer(
            ignoring: locked || _useGlobalTheme,
            child: Column(
              children: [
                _panelPresetCard('Student Panel Theme', _studentTheme, presets, (p) {
                  setState(() {
                    _studentTheme = {
                      ..._studentTheme,
                      'primaryColor': p.primary,
                      'sidebarColor': p.sidebar,
                      'accentColor': p.accent,
                    };
                  });
                }),
                const SizedBox(height: 12),
                _panelPresetCard('Tutor Panel Theme', _tutorTheme, presets, (p) {
                  setState(() {
                    _tutorTheme = {
                      ..._tutorTheme,
                      'primaryColor': p.primary,
                      'sidebarColor': p.sidebar,
                      'accentColor': p.accent,
                    };
                  });
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _panelPresetCard(
    String title,
    Map<String, dynamic> theme,
    List<({String name, String primary, String sidebar, String accent})> presets,
    ValueChanged<({String name, String primary, String sidebar, String accent})> onPick,
  ) {
    return SapienceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
              _swatch(theme['primaryColor']?.toString()),
              const SizedBox(width: 5),
              _swatch(theme['sidebarColor']?.toString()),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in presets)
                ChoiceChip(
                  avatar: _swatch(p.primary, size: 14),
                  label: Text(p.name, style: const TextStyle(fontSize: 11.5)),
                  selected: theme['primaryColor']?.toString().toLowerCase() == p.primary.toLowerCase(),
                  onSelected: (_) => onPick(p),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _swatch(String? hex, {double size = 20}) {
    Color c = AppColors.primary;
    if (hex != null && hex.startsWith('#') && hex.length == 7) {
      final parsed = int.tryParse(hex.substring(1), radix: 16);
      if (parsed != null) c = Color(0xFF000000 | parsed);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black12),
      ),
    );
  }

  Widget _buildRulesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SapienceCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Text('Discovery & Join Requests', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              ),
              SwitchListTile(
                title: const Text('Show Institute in Search', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                subtitle: const Text('Allow discovery by name or city.', style: TextStyle(fontSize: 11.5)),
                value: _isListedInSearch,
                onChanged: (v) => setState(() => _isListedInSearch = v),
              ),
              SwitchListTile(
                title: const Text('Accept Student Join Requests', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                value: _acceptSelfJoinRequests,
                onChanged: (v) => setState(() => _acceptSelfJoinRequests = v),
              ),
              SwitchListTile(
                title: const Text('Accept Tutor Join Requests', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                value: _acceptTutorRequests,
                onChanged: (v) => setState(() => _acceptTutorRequests = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SapienceCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Text('Invitations & Member Rules', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              ),
              SwitchListTile(
                title: const Text('Enable Invite Links', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                subtitle: const Text('When OFF, add users directly via Students/Tutors.', style: TextStyle(fontSize: 11.5)),
                value: _allowInvites,
                onChanged: (v) => setState(() => _allowInvites = v),
              ),
              SwitchListTile(
                title: const Text('Auto-Approve Institute Courses', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                value: _autoApproveCourses,
                onChanged: (v) => setState(() => _autoApproveCourses = v),
              ),
              SwitchListTile(
                title: const Text('Auto-Approve Tutor Requests', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                value: _autoApproveTutors,
                onChanged: (v) => setState(() => _autoApproveTutors = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.innerSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.lock_outline_rounded, size: 18, color: Colors.grey),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Global self-registration (${_globalAllowReg ? 'Enabled' : 'Admin-Only'}) and platform commission ($_globalCommission%) are managed by SuperAdmin.',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

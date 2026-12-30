import 'package:flutter/material.dart';
import '../../services/admin_operations_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';

class CategoriesTab extends StatefulWidget {
  const CategoriesTab({super.key});

  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _categories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      if (_categories.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final res = await AdminOperationsService.getCategories();
      if (!mounted) return;
      setState(() {
        _categories = ((res['categories'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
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

  void _openCategorySheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final iconCtrl = TextEditingController(text: existing?['icon']?.toString() ?? '📚');
    bool saving = false;

    showAdminSheet(
      context,
      title: isEdit ? 'Edit Category' : 'Add Category',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Category Name *')),
            const SizedBox(height: 12),
            TextField(controller: iconCtrl, decoration: const InputDecoration(labelText: 'Emoji / Icon')),
            const SizedBox(height: 12),
            TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().isEmpty) {
                        showAdminSnack(ctx, 'Category name is required.', isError: true);
                        return;
                      }
                      setSheetState(() => saving = true);
                      try {
                        final body = {
                          'name': nameCtrl.text.trim(),
                          'description': descCtrl.text.trim(),
                          'icon': iconCtrl.text.trim().isEmpty ? '📚' : iconCtrl.text.trim(),
                        };
                        if (isEdit) {
                          await AdminOperationsService.updateCategory(existing['_id'].toString(), body);
                        } else {
                          await AdminOperationsService.createCategory(body);
                        }
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!mounted) return;
                        showAdminSnack(context, isEdit ? 'Category updated.' : 'Category created.');
                        _load();
                      } catch (e) {
                        setSheetState(() => saving = false);
                        if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                      }
                    },
              child: Text(isEdit ? 'Save Changes' : 'Create Category'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(Map<String, dynamic> cat) async {
    final ok = await showAdminConfirmDialog(
      context,
      title: 'Delete Category',
      message: 'Delete "${cat['name']}"?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await AdminOperationsService.deleteCategory(cat['_id'].toString());
      if (mounted) showAdminSnack(context, 'Category deleted.');
      _load();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_cats',
        onPressed: () => _openCategorySheet(),
        backgroundColor: const Color(0xFFD97706),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Category', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryWidget(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _categories.isEmpty
                      ? ListView(
                          children: [
                            EmptyStateWidget(
                              icon: Icons.label_outline_rounded,
                              title: 'No Categories',
                              subtitle: 'Organize courses by subjects or exam categories.',
                              actionText: 'Add Category',
                              onAction: () => _openCategorySheet(),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                          itemCount: _categories.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final c = _categories[i];
                            return SapienceCard(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: const Color(0xFFFFF7ED),
                                    child: Text(
                                      (c['icon']?.toString().isNotEmpty ?? false)
                                          ? c['icon'].toString()
                                          : '📚',
                                      style: const TextStyle(fontSize: 20),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(c['name']?.toString() ?? '', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                                        if ((c['description']?.toString() ?? '').isNotEmpty)
                                          Text(
                                            c['description'].toString(),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    onPressed: () => _openCategorySheet(existing: c),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.error),
                                    onPressed: () => _delete(c),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}

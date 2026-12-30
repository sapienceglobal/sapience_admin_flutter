import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/admin_operations_service.dart';
import '../../services/admin_people_service.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/sapience_ui.dart';
import 'course_detail_screen.dart';

class CoursesTab extends StatefulWidget {
  const CoursesTab({super.key});

  @override
  State<CoursesTab> createState() => _CoursesTabState();
}

class _CoursesTabState extends State<CoursesTab> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _tutors = [];
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      if (_courses.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        AdminOperationsService.getCourses(),
        AdminOperationsService.getCategories().catchError((_) => <String, dynamic>{}),
        AdminPeopleService.getTutors().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      setState(() {
        _courses = ((results[0]['courses'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _stats = (results[0]['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        _categories = ((results[1]['categories'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _tutors = ((results[2]['tutors'] as List?) ?? [])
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

  List<Map<String, dynamic>> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _courses.where((c) {
      final st = (c['status'] ?? '').toString().toLowerCase();
      if (_filter == 'published' && st != 'published') return false;
      if (_filter == 'pending' && st != 'pending' && st != 'draft') return false;
      if (_filter == 'suspended' && st != 'suspended' && st != 'rejected') return false;
      if (q.isEmpty) return true;
      return (c['title'] ?? '').toString().toLowerCase().contains(q);
    }).toList();
  }

  void _openCourseSheet({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final priceCtrl = TextEditingController(text: (existing?['price'] ?? 0).toString());
    final durationCtrl = TextEditingController(text: (existing?['duration'] ?? 0).toString());
    final thumbCtrl = TextEditingController(text: existing?['thumbnail']?.toString() ?? '');
    final langCtrl = TextEditingController(text: existing?['language']?.toString() ?? 'English');

    String level = existing?['level']?.toString() ?? 'beginner';
    String status = existing?['status']?.toString() ?? 'published';

    final existingCat = existing?['categoryId'];
    String? categoryId = existingCat is Map
        ? existingCat['_id']?.toString()
        : existingCat?.toString();
    categoryId ??= _categories.isNotEmpty ? _categories.first['_id']?.toString() : null;

    final existingTutor = existing?['tutorId'];
    String? tutorProfileId = existingTutor is Map
        ? existingTutor['_id']?.toString()
        : existingTutor?.toString();

    final validTutors = _tutors.where((t) => t['tutorId'] != null).toList();
    if (tutorProfileId != null &&
        !validTutors.any((t) => t['tutorId'].toString() == tutorProfileId)) {
      tutorProfileId = null;
    }

    bool uploading = false;
    bool saving = false;

    showAdminSheet(
      context,
      title: isEdit ? 'Edit Course' : 'Create Course',
      subtitle: 'Configure course info, category, pricing & instructor.',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> pickThumbnail() async {
            final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
            if (picked == null) return;
            setSheetState(() => uploading = true);
            try {
              final res = await ApiService.uploadImage(File(picked.path));
              final url = (res['imageUrl'] ?? res['url'] ?? res['data']?['url'] ?? '').toString();
              if (url.isNotEmpty) {
                thumbCtrl.text = url;
                if (ctx.mounted) showAdminSnack(ctx, 'Thumbnail uploaded.');
              }
            } catch (e) {
              if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
            } finally {
              setSheetState(() => uploading = false);
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Course Title *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description *'),
              ),
              const SizedBox(height: 12),
              if (_categories.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: _categories.any((c) => c['_id'].toString() == categoryId) ? categoryId : null,
                  decoration: const InputDecoration(labelText: 'Category *'),
                  items: _categories
                      .map((c) => DropdownMenuItem(
                            value: c['_id'].toString(),
                            child: Text(c['name']?.toString() ?? 'Category'),
                          ))
                      .toList(),
                  onChanged: (v) => setSheetState(() => categoryId = v),
                ),
                const SizedBox(height: 12),
              ],
              if (validTutors.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: tutorProfileId,
                  decoration: const InputDecoration(labelText: 'Assign Tutor (Optional)'),
                  items: validTutors
                      .map((t) => DropdownMenuItem(
                            value: t['tutorId'].toString(),
                            child: Text(t['name']?.toString() ?? 'Tutor'),
                          ))
                      .toList(),
                  onChanged: (v) => setSheetState(() => tutorProfileId = v),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Price (₹)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: durationCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Duration (hrs)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: ['beginner', 'intermediate', 'advanced'].contains(level) ? level : 'beginner',
                      decoration: const InputDecoration(labelText: 'Level'),
                      items: const [
                        DropdownMenuItem(value: 'beginner', child: Text('Beginner')),
                        DropdownMenuItem(value: 'intermediate', child: Text('Intermediate')),
                        DropdownMenuItem(value: 'advanced', child: Text('Advanced')),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => level = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: ['published', 'draft', 'pending', 'suspended'].contains(status) ? status : 'published',
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'published', child: Text('Published')),
                        DropdownMenuItem(value: 'draft', child: Text('Draft')),
                        DropdownMenuItem(value: 'pending', child: Text('Pending')),
                        DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => status = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: langCtrl,
                decoration: const InputDecoration(labelText: 'Language'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: thumbCtrl,
                      decoration: const InputDecoration(labelText: 'Thumbnail URL'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: uploading ? null : pickThumbnail,
                    icon: uploading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.upload_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (titleCtrl.text.trim().isEmpty || descCtrl.text.trim().isEmpty) {
                          showAdminSnack(ctx, 'Title and description are required.', isError: true);
                          return;
                        }
                        if (categoryId == null) {
                          showAdminSnack(ctx, 'Create a category first.', isError: true);
                          return;
                        }
                        setSheetState(() => saving = true);
                        try {
                          final payload = <String, dynamic>{
                            'title': titleCtrl.text.trim(),
                            'description': descCtrl.text.trim(),
                            'categoryId': categoryId,
                            if (tutorProfileId != null) 'tutorId': tutorProfileId,
                            'price': double.tryParse(priceCtrl.text.trim()) ?? 0,
                            'duration': double.tryParse(durationCtrl.text.trim()) ?? 0,
                            'level': level,
                            'status': status,
                            'language': langCtrl.text.trim().isEmpty ? 'English' : langCtrl.text.trim(),
                            if (thumbCtrl.text.trim().isNotEmpty) 'thumbnail': thumbCtrl.text.trim(),
                          };
                          if (isEdit) {
                            await AdminOperationsService.updateCourse(existing['_id'].toString(), payload);
                          } else {
                            await AdminOperationsService.createCourse(payload);
                          }
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          showAdminSnack(context, isEdit ? 'Course updated.' : 'Course created.');
                          _load();
                        } catch (e) {
                          setSheetState(() => saving = false);
                          if (ctx.mounted) showAdminSnack(ctx, e.toString(), isError: true);
                        }
                      },
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                child: saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(isEdit ? 'Save Changes' : 'Create Course'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleAction(Map<String, dynamic> course, String action) async {
    final id = course['_id'].toString();
    try {
      if (action == 'edit') {
        _openCourseSheet(existing: course);
        return;
      }
      if (action == 'publish' || action == 'suspend') {
        final next = action == 'publish' ? 'published' : 'suspended';
        await AdminOperationsService.updateCourseStatus(id, next);
        if (mounted) showAdminSnack(context, 'Course marked as $next.');
        _load();
        return;
      }
      if (action == 'delete') {
        final ok = await showAdminConfirmDialog(
          context,
          title: 'Delete Course',
          message: 'Delete "${course['title']}" permanently?',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (!ok) return;
        await AdminOperationsService.deleteCourse(id);
        if (mounted) showAdminSnack(context, 'Course deleted.');
        _load();
      }
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_courses',
        onPressed: () => _openCourseSheet(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Course', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryWidget(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                    children: [
                      AdminMiniStatsRow(
                        items: [
                          (label: 'Total', value: '${_stats['total'] ?? _courses.length}', color: AppColors.primary),
                          (label: 'Published', value: '${_stats['published'] ?? 0}', color: const Color(0xFF0E7C4A)),
                          (label: 'Pending', value: '${_stats['draft'] ?? 0}', color: const Color(0xFFD97706)),
                          (label: 'Suspended', value: '${_stats['inactive'] ?? 0}', color: const Color(0xFFC62828)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AdminSearchFilterBar(
                        controller: _searchCtrl,
                        hintText: 'Search courses...',
                        onChanged: (_) => setState(() {}),
                        selectedFilter: _filter,
                        onFilterSelected: (f) => setState(() => _filter = f),
                        filters: const [
                          (id: 'all', label: 'All'),
                          (id: 'published', label: 'Published'),
                          (id: 'pending', label: 'Pending / Draft'),
                          (id: 'suspended', label: 'Suspended'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        EmptyStateWidget(
                          icon: Icons.layers_outlined,
                          title: 'No Courses Found',
                          subtitle: 'Create your first institute course.',
                          actionText: 'Create Course',
                          onAction: () => _openCourseSheet(),
                        )
                      else
                        for (final c in items) ...[
                          SapienceCard(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CourseDetailScreen(courseId: c['_id'].toString()),
                              ),
                            ),
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(12),
                                    image: (c['thumbnail']?.toString() ?? '').startsWith('http')
                                        ? DecorationImage(
                                            image: NetworkImage(c['thumbnail'].toString()),
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                                  ),
                                  child: (c['thumbnail']?.toString() ?? '').startsWith('http')
                                      ? null
                                      : const Icon(Icons.menu_book_rounded, color: AppColors.primary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c['title']?.toString() ?? 'Course',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${(c['categoryId'] is Map ? c['categoryId']['name'] : 'General') ?? 'General'} · ${formatInr(c['price'] as num?)}',
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                      ),
                                      const SizedBox(height: 5),
                                      AdminStatusPill(status: c['status']?.toString() ?? 'draft'),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (a) => _handleAction(c, a),
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    if (c['status'] != 'published')
                                      const PopupMenuItem(value: 'publish', child: Text('Publish')),
                                    if (c['status'] == 'published')
                                      const PopupMenuItem(value: 'suspend', child: Text('Suspend')),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete', style: TextStyle(color: AppColors.error)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }
}

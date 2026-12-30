import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../widgets/sapience_ui.dart';
import 'batches_tab.dart';
import 'branches_tab.dart';
import 'categories_tab.dart';
import 'courses_tab.dart';

class AcademicsHubScreen extends StatefulWidget {
  final int initialIndex;
  const AcademicsHubScreen({super.key, this.initialIndex = 0});

  @override
  State<AcademicsHubScreen> createState() => _AcademicsHubScreenState();
}

class _AcademicsHubScreenState extends State<AcademicsHubScreen> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, 3);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SapienceBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Academics',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.navy,
                        letterSpacing: -0.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SapienceSegmentedTabs(
                      currentIndex: _index,
                      tabs: const ['Courses', 'Batches', 'Categories', 'Branches'],
                      onChanged: (i) => setState(() => _index = i),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: const [
                    CoursesTab(),
                    BatchesTab(),
                    CategoriesTab(),
                    BranchesTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

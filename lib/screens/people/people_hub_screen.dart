import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../widgets/sapience_ui.dart';
import 'invites_tab.dart';
import 'leaves_tab.dart';
import 'students_tab.dart';
import 'tutors_tab.dart';

class PeopleHubScreen extends StatefulWidget {
  final int initialIndex;
  const PeopleHubScreen({super.key, this.initialIndex = 0});

  @override
  State<PeopleHubScreen> createState() => _PeopleHubScreenState();
}

class _PeopleHubScreenState extends State<PeopleHubScreen> {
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
                      'People Management',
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
                      tabs: const ['Students', 'Tutors', 'Invites', 'Leaves'],
                      onChanged: (i) => setState(() => _index = i),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: const [
                    StudentsTab(),
                    TutorsTab(),
                    InvitesTab(),
                    LeavesTab(),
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

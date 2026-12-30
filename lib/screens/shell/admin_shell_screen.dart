import 'package:flutter/material.dart';
import '../../widgets/sapience_ui.dart';
import '../academics/academics_hub_screen.dart';
import '../dashboard/admin_dashboard_screen.dart';
import '../finance/finance_hub_screen.dart';
import '../more/more_hub_screen.dart';
import '../people/people_hub_screen.dart';

/// Shared navigation shell with 5 tabs: Home, People, Academics, Finance, More.
class AdminShellScreen extends StatefulWidget {
  const AdminShellScreen({super.key});

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  int _tabIndex = 0;
  int _peopleInitialSubTab = 0;
  int _academicsInitialSubTab = 0;
  int _financeInitialSubTab = 0;

  // Keys to bump when a dashboard shortcut jumps into a specific sub-tab
  int _peopleKeySeed = 0;
  int _academicsKeySeed = 0;
  int _financeKeySeed = 0;

  void _navigateToTab(int tab, {int subTab = 0}) {
    setState(() {
      _tabIndex = tab;
      if (tab == 1) {
        _peopleInitialSubTab = subTab;
        _peopleKeySeed++;
      } else if (tab == 2) {
        _academicsInitialSubTab = subTab;
        _academicsKeySeed++;
      } else if (tab == 3) {
        _financeInitialSubTab = subTab;
        _financeKeySeed++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      AdminDashboardScreen(onNavigate: _navigateToTab),
      PeopleHubScreen(
        key: ValueKey('people_$_peopleKeySeed'),
        initialIndex: _peopleInitialSubTab,
      ),
      AcademicsHubScreen(
        key: ValueKey('academics_$_academicsKeySeed'),
        initialIndex: _academicsInitialSubTab,
      ),
      FinanceHubScreen(
        key: ValueKey('finance_$_financeKeySeed'),
        initialIndex: _financeInitialSubTab,
      ),
      const MoreHubScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: screens,
      ),
      bottomNavigationBar: SapienceBottomNav(
        currentIndex: _tabIndex,
        onTap: (index) => setState(() => _tabIndex = index),
        items: const [
          SapienceNavItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Home',
          ),
          SapienceNavItem(
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            label: 'People',
          ),
          SapienceNavItem(
            icon: Icons.menu_book_outlined,
            activeIcon: Icons.menu_book_rounded,
            label: 'Academics',
          ),
          SapienceNavItem(
            icon: Icons.account_balance_wallet_outlined,
            activeIcon: Icons.account_balance_wallet_rounded,
            label: 'Finance',
          ),
          SapienceNavItem(
            icon: Icons.grid_view_outlined,
            activeIcon: Icons.grid_view_rounded,
            label: 'More',
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../widgets/sapience_ui.dart';
import 'earnings_tab.dart';
import 'fees_tab.dart';
import 'payouts_tab.dart';

class FinanceHubScreen extends StatefulWidget {
  final int initialIndex;
  const FinanceHubScreen({super.key, this.initialIndex = 0});

  @override
  State<FinanceHubScreen> createState() => _FinanceHubScreenState();
}

class _FinanceHubScreenState extends State<FinanceHubScreen> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, 2);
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
                      'Finance & Billing',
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
                      tabs: const ['Fees', 'Earnings', 'Payouts'],
                      onChanged: (i) => setState(() => _index = i),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: const [
                    FeesTab(),
                    EarningsTab(),
                    PayoutsTab(),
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

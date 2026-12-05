import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/monitor_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/disclaimer_banner.dart';
import 'calibrate_screen.dart';
import 'connect_screen.dart';
import 'history_screen.dart';
import 'monitor_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MonitorController>();
    final s = ctrl.strings;
    final idx = ctrl.selectedTabIndex;

    final screens = const [
      MonitorScreen(),
      HistoryScreen(),
      CalibrateScreen(),
      SettingsScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.monitor_heart, color: CardioColors.ecg),
                const SizedBox(width: 8),
                Text(s.appTitle, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.4)),
              ],
            ),
            actions: [
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ConnectScreen()),
                ),
                icon: const Icon(Icons.bluetooth, size: 18, color: CardioColors.ppg),
                label: Text(s.connect, style: const TextStyle(color: CardioColors.ppg)),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: isDesktop
                    ? Row(
                        children: [
                          NavigationRail(
                            backgroundColor: CardioColors.panel,
                            selectedIndex: idx,
                            onDestinationSelected: ctrl.setTab,
                            labelType: NavigationRailLabelType.all,
                            destinations: [
                              NavigationRailDestination(
                                icon: const Icon(Icons.monitor_heart_outlined),
                                selectedIcon: const Icon(Icons.monitor_heart, color: CardioColors.ecg),
                                label: Text(s.navMonitor),
                              ),
                              NavigationRailDestination(
                                icon: const Icon(Icons.history_outlined),
                                selectedIcon: const Icon(Icons.history, color: CardioColors.ppg),
                                label: Text(s.navHistory),
                              ),
                              NavigationRailDestination(
                                icon: const Icon(Icons.tune_outlined),
                                selectedIcon: const Icon(Icons.tune, color: CardioColors.bp),
                                label: Text(s.navCalibrate),
                              ),
                              NavigationRailDestination(
                                icon: const Icon(Icons.settings_outlined),
                                selectedIcon: const Icon(Icons.settings, color: CardioColors.text),
                                label: Text(s.navSettings),
                              ),
                            ],
                          ),
                          const VerticalDivider(width: 1, color: CardioColors.border),
                          Expanded(child: IndexedStack(index: idx, children: screens)),
                        ],
                      )
                    : IndexedStack(index: idx, children: screens),
              ),
              DisclaimerBanner(text: s.disclaimer),
            ],
          ),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: idx,
                  onDestinationSelected: ctrl.setTab,
                  destinations: [
                    NavigationDestination(icon: const Icon(Icons.monitor_heart), label: s.navMonitor),
                    NavigationDestination(icon: const Icon(Icons.history), label: s.navHistory),
                    NavigationDestination(icon: const Icon(Icons.tune), label: s.navCalibrate),
                    NavigationDestination(icon: const Icon(Icons.settings), label: s.navSettings),
                  ],
                ),
        );
      },
    );
  }
}

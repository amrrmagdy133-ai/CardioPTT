import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/vitals_models.dart';
import '../state/monitor_controller.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _userCtrl = TextEditingController();

  @override
  void dispose() {
    _userCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MonitorController>();
    final s = ctrl.strings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(s.language, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('English')),
                    ButtonSegment(value: true, label: Text('العربية')),
                  ],
                  selected: {ctrl.isArabic},
                  onSelectionChanged: (set) => ctrl.toggleLanguage(set.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // User Profile Card (Calibration saved per user)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.userProfile, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                if (ctrl.users.isNotEmpty)
                  DropdownButtonFormField<UserProfile>(
                    value: ctrl.activeUser,
                    items: ctrl.users
                        .map((u) => DropdownMenuItem(value: u, child: Text(u.name)))
                        .toList(),
                    onChanged: (u) {
                      if (u != null) ctrl.selectUser(u);
                    },
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _userCtrl,
                        decoration: InputDecoration(hintText: s.addUser),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () async {
                        if (_userCtrl.text.trim().isEmpty) return;
                        await ctrl.createUser(_userCtrl.text);
                        _userCtrl.clear();
                      },
                      child: Text(s.addUser),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        Card(
          child: SwitchListTile(
            title: Text(s.buzzerAlerts),
            value: ctrl.buzzerAlertsEnabled,
            onChanged: ctrl.toggleBuzzerAlerts,
          ),
        ),
        const SizedBox(height: 12),

        Card(
          child: SwitchListTile(
            title: Text(s.simulatorToggle),
            subtitle: Text(s.simulatorHint, style: const TextStyle(color: CardioColors.muted, fontSize: 12)),
            value: ctrl.isDemoMode,
            onChanged: ctrl.setDemoMode,
          ),
        ),
      ],
    );
  }
}

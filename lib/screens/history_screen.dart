import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../state/monitor_controller.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MonitorController>();
    final s = ctrl.strings;
    final df = DateFormat('yyyy-MM-dd  HH:mm');

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(s.historyTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              FilledButton.icon(
                onPressed: ctrl.sessions.isEmpty
                    ? null
                    : () async {
                        final path = await ctrl.exportCsv();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${s.csvExported} $path')),
                          );
                        }
                      },
                icon: const Icon(Icons.download),
                label: Text(s.exportAllCsv),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ctrl.sessions.isEmpty
                ? Center(child: Text(s.noSessions, style: const TextStyle(color: CardioColors.muted)))
                : ListView.separated(
                    itemCount: ctrl.sessions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final rec = ctrl.sessions[idx];
                      final bpStr = (rec.systolicMmHg != null && rec.diastolicMmHg != null)
                          ? '${rec.systolicMmHg!.toStringAsFixed(0)}/${rec.diastolicMmHg!.toStringAsFixed(0)} mmHg'
                          : s.notCalibrated;
                      return Card(
                        child: ListTile(
                          title: Text(
                            '${rec.userName}  •  ${df.format(rec.timestamp)}',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text('HR: ${rec.hrBpm?.toStringAsFixed(0) ?? "--"} bpm', style: const TextStyle(color: CardioColors.ecg)),
                                Text('SpO2: ${rec.spo2Percent?.toStringAsFixed(0) ?? "--"}%', style: const TextStyle(color: CardioColors.ppg)),
                                Text('PTT: ${rec.pttMs?.toStringAsFixed(0) ?? "--"} ms', style: const TextStyle(color: CardioColors.muted)),
                                Text('BP: $bpStr', style: const TextStyle(color: CardioColors.bp)),
                                Text('HRV: ${rec.hrvRmssdMs?.toStringAsFixed(0) ?? "--"} ms', style: const TextStyle(color: CardioColors.muted)),
                              ],
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: CardioColors.danger),
                            onPressed: rec.id != null ? () => ctrl.deleteSession(rec.id!) : null,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

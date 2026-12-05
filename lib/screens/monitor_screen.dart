import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/monitor_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';
import '../widgets/status_chips_bar.dart';
import '../widgets/waveform_painter.dart';
import 'connect_screen.dart';

class MonitorScreen extends StatelessWidget {
  const MonitorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MonitorController>();
    final s = ctrl.strings;
    final v = ctrl.vitals;

    final bpValue = v.isCalibrated && v.systolicMmHg != null && v.diastolicMmHg != null
        ? '${v.systolicMmHg!.toStringAsFixed(0)}/${v.diastolicMmHg!.toStringAsFixed(0)}'
        : s.notCalibrated;

    final bpTile = MetricTile(
      title: s.estimatedBp,
      value: bpValue,
      unit: v.isCalibrated ? s.mmhg : '',
      accentColor: CardioColors.bp,
      icon: Icons.speed,
      isHero: true,
      subtitle: ctrl.activeUser?.name,
    );

    final hrTile = MetricTile(
      title: s.heartRate,
      value: v.heartRateBpm != null ? v.heartRateBpm!.toStringAsFixed(0) : '--',
      unit: s.bpm,
      accentColor: CardioColors.ecg,
      icon: Icons.favorite,
    );

    final spo2Tile = MetricTile(
      title: s.spo2,
      value: v.spo2Percent != null ? v.spo2Percent!.toStringAsFixed(0) : '--',
      unit: '%',
      accentColor: CardioColors.ppg,
      icon: Icons.water_drop,
    );

    final pttTile = MetricTile(
      title: s.ptt,
      value: v.pttMs != null ? v.pttMs!.toStringAsFixed(0) : '--',
      unit: s.ms,
      accentColor: CardioColors.bp,
      icon: Icons.timer_outlined,
    );

    final hrvTile = MetricTile(
      title: s.hrv,
      value: v.hrvRmssdMs != null ? v.hrvRmssdMs!.toStringAsFixed(0) : '--',
      unit: s.ms,
      accentColor: CardioColors.ecg,
      icon: Icons.graphic_eq,
    );

    final actionBar = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: ctrl.isStreaming ? ctrl.stopStreaming : ctrl.startStreaming,
          style: FilledButton.styleFrom(
            backgroundColor: ctrl.isStreaming ? CardioColors.danger : CardioColors.ecg,
            foregroundColor: CardioColors.background,
          ),
          icon: Icon(ctrl.isStreaming ? Icons.stop : Icons.play_arrow, size: 18),
          label: Text(ctrl.isStreaming ? s.stop : s.start),
        ),
        OutlinedButton.icon(
          onPressed: ctrl.toggleFreeze,
          icon: Icon(ctrl.isFrozen ? Icons.play_circle_outline : Icons.pause_circle_outline, size: 18),
          label: Text(ctrl.isFrozen ? s.resume : s.freeze),
        ),
        OutlinedButton.icon(
          onPressed: () => ctrl.setTab(2),
          icon: const Icon(Icons.tune, size: 18),
          label: Text(s.calibrate),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            await ctrl.saveCurrentSession();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(s.sessionSaved)),
              );
            }
          },
          icon: const Icon(Icons.save_outlined, size: 18),
          label: Text(s.saveSession),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            final path = await ctrl.exportCsv();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${s.csvExported} $path')),
              );
            }
          },
          icon: const Icon(Icons.download_outlined, size: 18),
          label: Text(s.exportCsv),
        ),
      ],
    );

    final waveWidget = WaveformPanel(
      ecgSamples: ctrl.visibleEcg,
      ppgSamples: ctrl.visiblePpg,
      pttMarker: ctrl.visiblePttMarker,
      isFrozen: ctrl.isFrozen,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        return Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: StatusChipsBar(
                      onBluetoothTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ConnectScreen()),
                      ),
                    ),
                  ),
                ],
              ),
              if (ctrl.activeAlertMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: CardioColors.danger.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: CardioColors.danger),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: CardioColors.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ctrl.activeAlertMessage!,
                          style: const TextStyle(color: CardioColors.text, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (isWide)
                // Windows Desktop Landscape: Waves on left, Tiles on right
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 62,
                        child: Column(
                          children: [
                            Expanded(child: waveWidget),
                            const SizedBox(height: 12),
                            Align(alignment: AlignmentDirectional.centerStart, child: actionBar),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 38,
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              bpTile,
                              const SizedBox(height: 10),
                              Row(children: [Expanded(child: hrTile), const SizedBox(width: 10), Expanded(child: spo2Tile)]),
                              const SizedBox(height: 10),
                              Row(children: [Expanded(child: pttTile), const SizedBox(width: 10), Expanded(child: hrvTile)]),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                // Android Portrait: Waves on top, BP in middle, 2x2 grid + controls below
                Expanded(
                  child: ListView(
                    children: [
                      SizedBox(height: 250, child: waveWidget),
                      const SizedBox(height: 12),
                      bpTile,
                      const SizedBox(height: 10),
                      Row(children: [Expanded(child: hrTile), const SizedBox(width: 10), Expanded(child: spo2Tile)]),
                      const SizedBox(height: 10),
                      Row(children: [Expanded(child: pttTile), const SizedBox(width: 10), Expanded(child: hrvTile)]),
                      const SizedBox(height: 14),
                      actionBar,
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

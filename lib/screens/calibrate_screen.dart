import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/monitor_controller.dart';
import '../theme/app_theme.dart';

class CalibrateScreen extends StatefulWidget {
  const CalibrateScreen({super.key});

  @override
  State<CalibrateScreen> createState() => _CalibrateScreenState();
}

class _CalibrateScreenState extends State<CalibrateScreen> {
  final _sysCtrl = TextEditingController();
  final _diaCtrl = TextEditingController();
  final _pttCtrl = TextEditingController();

  @override
  void dispose() {
    _sysCtrl.dispose();
    _diaCtrl.dispose();
    _pttCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MonitorController>();
    final s = ctrl.strings;
    final cal = ctrl.activeCalibration;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(s.calibrationTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(s.calibrationSubtitle, style: const TextStyle(color: CardioColors.muted, fontSize: 13)),
        const SizedBox(height: 16),

        // Input Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _sysCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: s.systolic),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _diaCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: s.diastolic),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pttCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: s.pttValue),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: ctrl.vitals.pttMs == null
                          ? null
                          : () {
                              _pttCtrl.text = ctrl.vitals.pttMs!.toStringAsFixed(1);
                            },
                      icon: const Icon(Icons.bolt, size: 18),
                      label: Text(s.captureLivePtt),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () async {
                        final sys = double.tryParse(_sysCtrl.text);
                        final dia = double.tryParse(_diaCtrl.text);
                        final ptt = double.tryParse(_pttCtrl.text);
                        if (sys == null || dia == null || ptt == null) return;
                        await ctrl.addCalibrationReading(pttMs: ptt, systolic: sys, diastolic: dia);
                        _sysCtrl.clear();
                        _diaCtrl.clear();
                        _pttCtrl.clear();
                      },
                      icon: const Icon(Icons.add),
                      label: Text(s.addPoint),
                    ),
                    FilledButton.icon(
                      onPressed: ctrl.calibrationPoints.length >= 3
                          ? () async {
                              final ok = await ctrl.fitAndSaveCalibration();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'Calibration fitted & saved!'
                                        : 'Need distinct PTT values to fit linear regression.'),
                                  ),
                                );
                              }
                            }
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: CardioColors.bp,
                        foregroundColor: CardioColors.background,
                      ),
                      icon: const Icon(Icons.functions),
                      label: Text(s.fitModel),
                    ),
                    if (ctrl.calibrationPoints.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: ctrl.clearCalibration,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(s.clearPoints),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Active Calibration Summary
        if (cal != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.activeModel, style: const TextStyle(color: CardioColors.bp, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text('SBP = ${cal.sysA.toStringAsFixed(2)} + (${cal.sysB.toStringAsFixed(4)}) × PTT   [R² = ${cal.sysR2.toStringAsFixed(3)}]'),
                  const SizedBox(height: 4),
                  Text('DBP = ${cal.diaA.toStringAsFixed(2)} + (${cal.diaB.toStringAsFixed(4)}) × PTT   [R² = ${cal.diaR2.toStringAsFixed(3)}]'),
                ],
              ),
            ),
          ),

        const SizedBox(height: 12),
        Text(
          '${ctrl.calibrationPoints.length} / 3+ ${s.needMorePoints}',
          style: const TextStyle(color: CardioColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 8),

        // Saved Points List
        ...ctrl.calibrationPoints.map(
          (pt) => Card(
            child: ListTile(
              leading: const Icon(Icons.scatter_plot, color: CardioColors.ppg),
              title: Text(
                'BP: ${pt.systolic.toStringAsFixed(0)}/${pt.diastolic.toStringAsFixed(0)} mmHg   •   PTT: ${pt.pttMs.toStringAsFixed(1)} ms',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close, color: CardioColors.danger),
                onPressed: pt.id != null ? () => ctrl.removeCalibrationPoint(pt.id!) : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

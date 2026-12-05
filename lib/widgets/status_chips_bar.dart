import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ble_service.dart';
import '../state/monitor_controller.dart';
import '../theme/app_theme.dart';

class StatusChipsBar extends StatelessWidget {
  final VoidCallback onBluetoothTap;
  const StatusChipsBar({super.key, required this.onBluetoothTap});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MonitorController>();
    final s = ctrl.strings;
    final v = ctrl.vitals;

    final ecgOk = !v.anyLeadOff && (ctrl.bleState == BleConnState.connected || ctrl.isDemoMode);
    final ppgOk = v.fingerDetected && (ctrl.bleState == BleConnState.connected || ctrl.isDemoMode);
    final btConnected = ctrl.bleState == BleConnState.connected;

    String btLabel = s.disconnected;
    Color btColor = CardioColors.muted;
    if (ctrl.isDemoMode) {
      btLabel = s.demoMode;
      btColor = CardioColors.bp;
    } else if (btConnected) {
      btLabel = s.connected;
      btColor = CardioColors.ecg;
    } else if (ctrl.bleState == BleConnState.scanning || ctrl.bleState == BleConnState.connecting) {
      btLabel = s.scanning;
      btColor = CardioColors.ppg;
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _StatusChip(
          icon: Icons.monitor_heart_outlined,
          label: '${s.ecgLeads}: ${v.anyLeadOff ? s.leadOff : (ecgOk ? s.ok : "--")}',
          color: v.anyLeadOff ? CardioColors.danger : (ecgOk ? CardioColors.ecg : CardioColors.muted),
        ),
        _StatusChip(
          icon: Icons.fingerprint,
          label: '${s.ppgSignal}: ${ppgOk ? s.ok : (btConnected || ctrl.isDemoMode ? s.noFinger : "--")}',
          color: ppgOk ? CardioColors.ppg : ((btConnected || ctrl.isDemoMode) ? CardioColors.warning : CardioColors.muted),
        ),
        InkWell(
          onTap: onBluetoothTap,
          borderRadius: BorderRadius.circular(20),
          child: _StatusChip(
            icon: Icons.bluetooth,
            label: '${s.bluetooth}: $btLabel',
            color: btColor,
            interactive: true,
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool interactive;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
    this.interactive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          if (interactive) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 14, color: color),
          ],
        ],
      ),
    );
  }
}

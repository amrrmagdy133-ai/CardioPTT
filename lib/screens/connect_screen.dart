import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ble_service.dart';
import '../state/monitor_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/status_chips_bar.dart';

class ConnectScreen extends StatelessWidget {
  const ConnectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MonitorController>();
    final s = ctrl.strings;
    final isScanning = ctrl.bleState == BleConnState.scanning;
    final isConnected = ctrl.bleState == BleConnState.connected;

    return Scaffold(
      appBar: AppBar(title: Text('${s.bluetooth} — CardioPTT')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusChipsBar(onBluetoothTap: () {}),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: isScanning ? ctrl.ble.stopScan : ctrl.ble.startScan,
                  icon: Icon(isScanning ? Icons.stop : Icons.bluetooth_searching),
                  label: Text(isScanning ? s.stopScan : s.scanDevices),
                ),
                if (isConnected)
                  OutlinedButton.icon(
                    onPressed: ctrl.ble.disconnect,
                    icon: const Icon(Icons.link_off),
                    label: Text(s.disconnect),
                  ),
                if (isConnected)
                  OutlinedButton.icon(
                    onPressed: ctrl.sendBeep,
                    icon: const Icon(Icons.notifications_active),
                    label: Text(s.testBeep),
                  ),
                OutlinedButton.icon(
                  onPressed: () {
                    ctrl.setDemoMode(!ctrl.isDemoMode);
                    if (ctrl.isDemoMode) Navigator.pop(context);
                  },
                  icon: const Icon(Icons.science_outlined),
                  label: Text(ctrl.isDemoMode ? '${s.demoMode}: ON' : s.demoMode),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ctrl.discoveredDevices.isEmpty
                  ? Center(
                      child: Text(
                        isScanning ? s.scanning : 'Tap "${s.scanDevices}" to find CardioPTT ESP32',
                        style: const TextStyle(color: CardioColors.muted),
                      ),
                    )
                  : ListView.separated(
                      itemCount: ctrl.discoveredDevices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final dev = ctrl.discoveredDevices[index];
                        final isTarget = dev.name == BleService.targetName;
                        return Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: isTarget ? CardioColors.ecg : CardioColors.border,
                              width: isTarget ? 1.5 : 1,
                            ),
                          ),
                          child: ListTile(
                            leading: Icon(
                              Icons.bluetooth,
                              color: isTarget ? CardioColors.ecg : CardioColors.ppg,
                            ),
                            title: Text(
                              dev.name,
                              style: TextStyle(
                                fontWeight: isTarget ? FontWeight.w700 : FontWeight.w500,
                                color: isTarget ? CardioColors.ecg : CardioColors.text,
                              ),
                            ),
                            subtitle: Text(
                              '${dev.deviceId}  •  RSSI: ${dev.rssi ?? "--"} dBm',
                              style: const TextStyle(color: CardioColors.muted, fontSize: 12),
                            ),
                            trailing: FilledButton(
                              onPressed: () async {
                                ctrl.setDemoMode(false);
                                await ctrl.ble.connect(dev.deviceId);
                                if (context.mounted) Navigator.pop(context);
                              },
                              child: Text(s.connect),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

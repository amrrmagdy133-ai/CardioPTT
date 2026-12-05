import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:permission_handler/permission_handler.dart';
import 'package:universal_ble/universal_ble.dart';

class BleDiscoveredDevice {
  final String deviceId;
  final String name;
  final int? rssi;
  const BleDiscoveredDevice({required this.deviceId, required this.name, this.rssi});
}

enum BleConnState { disconnected, scanning, connecting, connected }

class BleService {
  static const String targetName = 'CardioPTT';
  static const String serviceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
  static const String dataCharUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8';
  static const String cmdCharUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a9';

  final _devicesCtrl = StreamController<List<BleDiscoveredDevice>>.broadcast();
  final _stateCtrl = StreamController<BleConnState>.broadcast();
  final _packetCtrl = StreamController<Uint8List>.broadcast();

  Stream<List<BleDiscoveredDevice>> get devicesStream => _devicesCtrl.stream;
  Stream<BleConnState> get stateStream => _stateCtrl.stream;
  Stream<Uint8List> get rawPacketStream => _packetCtrl.stream;

  final Map<String, BleDiscoveredDevice> _discovered = {};
  BleConnState _state = BleConnState.disconnected;
  BleConnState get state => _state;

  String? _connectedDeviceId;
  String? get connectedDeviceId => _connectedDeviceId;
  bool _manualDisconnect = false;
  Timer? _reconnectTimer;

  BleService() {
    UniversalBle.onScanResult = (BleDevice device) {
      final name = device.name ?? '';
      if (name.isEmpty) return;
      _discovered[device.deviceId] = BleDiscoveredDevice(
        deviceId: device.deviceId,
        name: name,
        rssi: device.rssi,
      );
      final list = _discovered.values.toList()
        ..sort((a, b) {
          if (a.name == targetName && b.name != targetName) return -1;
          if (b.name == targetName && a.name != targetName) return 1;
          return (b.rssi ?? -100).compareTo(a.rssi ?? -100);
        });
      _devicesCtrl.add(list);
    };

    UniversalBle.onConnectionChange = (String deviceId, bool isConnected, String? error) {
      if (deviceId != _connectedDeviceId) return;
      if (isConnected) {
        _setState(BleConnState.connected);
        _reconnectTimer?.cancel();
      } else {
        _setState(BleConnState.disconnected);
        if (!_manualDisconnect) {
          _scheduleReconnect(deviceId);
        }
      }
    };

    UniversalBle.onValueChange = (String deviceId, String charId, Uint8List value) {
      if (charId.toLowerCase() == dataCharUuid.toLowerCase()) {
        _packetCtrl.add(value);
      }
    };
  }

  void _setState(BleConnState s) {
    _state = s;
    _stateCtrl.add(s);
  }

  Future<bool> requestPermissions() async {
    if (!Platform.isAndroid) return true;
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
    return statuses[Permission.bluetoothScan]?.isGranted == true ||
        statuses[Permission.bluetoothConnect]?.isGranted == true;
  }

  Future<void> startScan() async {
    final ok = await requestPermissions();
    if (!ok) return;
    _discovered.clear();
    _devicesCtrl.add([]);
    _setState(BleConnState.scanning);
    await UniversalBle.startScan();
  }

  Future<void> stopScan() async {
    await UniversalBle.stopScan();
    if (_state == BleConnState.scanning) {
      _setState(BleConnState.disconnected);
    }
  }

  Future<void> connect(String deviceId) async {
    _manualDisconnect = false;
    _reconnectTimer?.cancel();
    await stopScan();
    _connectedDeviceId = deviceId;
    _setState(BleConnState.connecting);

    await UniversalBle.connect(deviceId);

    // Request MTU 185+ (247) where supported
    try {
      await UniversalBle.requestMtu(deviceId, 247);
    } catch (_) {}

    await UniversalBle.discoverServices(deviceId);
    await UniversalBle.setNotifiable(
      deviceId,
      serviceUuid,
      dataCharUuid,
      BleInputProperty.notification,
    );
    _setState(BleConnState.connected);
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    if (_connectedDeviceId != null) {
      try {
        await UniversalBle.disconnect(_connectedDeviceId!);
      } catch (_) {}
    }
    _connectedDeviceId = null;
    _setState(BleConnState.disconnected);
  }

  Future<void> sendCommand(String command) async {
    if (_connectedDeviceId == null || _state != BleConnState.connected) return;
    try {
      final bytes = Uint8List.fromList(utf8.encode(command));
      await UniversalBle.writeValue(
        _connectedDeviceId!,
        serviceUuid,
        cmdCharUuid,
        bytes,
        BleOutputProperty.withResponse,
      );
    } catch (_) {}
  }

  void _scheduleReconnect(String deviceId) {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), () async {
      if (_manualDisconnect || _state == BleConnState.connected) return;
      try {
        await connect(deviceId);
      } catch (_) {
        _scheduleReconnect(deviceId);
      }
    });
  }

  void dispose() {
    _reconnectTimer?.cancel();
    _devicesCtrl.close();
    _stateCtrl.close();
    _packetCtrl.close();
  }
}

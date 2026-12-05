import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../dsp/calibration_model.dart';
import '../dsp/signal_processor.dart';
import '../l10n/app_strings.dart';
import '../models/packet_parser.dart';
import '../models/vitals_models.dart';
import '../services/ble_service.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../services/demo_simulator.dart';

class MonitorController extends ChangeNotifier {
  final BleService ble = BleService();
  final DatabaseService db = DatabaseService();
  final SignalProcessor dsp = SignalProcessor();
  final DemoSimulator simulator = DemoSimulator();

  bool isArabic = false;
  bool buzzerAlertsEnabled = true;
  bool isFrozen = false;
  bool isStreaming = true;
  bool isDemoMode = false;

  BleConnState bleState = BleConnState.disconnected;
  List<BleDiscoveredDevice> discoveredDevices = [];

  List<UserProfile> users = [];
  UserProfile? activeUser;
  List<CalibrationPoint> calibrationPoints = [];
  CalibrationParams? activeCalibration;
  List<SessionRecord> sessions = [];

  VitalsSnapshot vitals = VitalsSnapshot(timestamp: DateTime.now());
  List<TimedSample> frozenEcg = [];
  List<TimedSample> frozenPpg = [];
  PttMarker? frozenPttMarker;

  String? activeAlertMessage;
  DateTime _lastBuzzerAlertAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _selectedTabIndex = 0;
  int get selectedTabIndex => _selectedTabIndex;

  StreamSubscription? _bleStateSub;
  StreamSubscription? _bleDevicesSub;
  StreamSubscription? _blePacketSub;

  AppStrings get strings => AppStrings(isArabic);

  MonitorController() {
    _init();
  }

  Future<void> _init() async {
    _bleStateSub = ble.stateStream.listen((state) {
      bleState = state;
      notifyListeners();
    });
    _bleDevicesSub = ble.devicesStream.listen((list) {
      discoveredDevices = list;
      notifyListeners();
    });
    _blePacketSub = ble.rawPacketStream.listen(_onRawPacket);

    await _loadUsersAndData();
  }

  Future<void> _loadUsersAndData() async {
    users = await db.getUsers();
    if (users.isNotEmpty) {
      activeUser ??= users.first;
      await _loadActiveUserCalibration();
    }
    sessions = await db.getSessions();
    notifyListeners();
  }

  Future<void> _loadActiveUserCalibration() async {
    if (activeUser == null) return;
    calibrationPoints = await db.getCalibrationPoints(activeUser!.id);
    activeCalibration = await db.getCalibration(activeUser!.id);
    vitals = vitals.copyWith(isCalibrated: activeCalibration != null);
    notifyListeners();
  }

  void setTab(int index) {
    _selectedTabIndex = index;
    notifyListeners();
  }

  void toggleLanguage(bool arabic) {
    isArabic = arabic;
    notifyListeners();
  }

  void toggleBuzzerAlerts(bool enabled) {
    buzzerAlertsEnabled = enabled;
    notifyListeners();
  }

  Future<void> selectUser(UserProfile user) async {
    activeUser = user;
    await _loadActiveUserCalibration();
  }

  Future<void> createUser(String name) async {
    if (name.trim().isEmpty) return;
    final user = await db.createUser(name.trim());
    users = await db.getUsers();
    activeUser = user;
    await _loadActiveUserCalibration();
  }

  void setDemoMode(bool enable) {
    isDemoMode = enable;
    dsp.reset();
    if (enable) {
      ble.disconnect();
      isStreaming = true;
      simulator.start(_onRawPacket);
    } else {
      simulator.stop();
    }
    notifyListeners();
  }

  Future<void> startStreaming() async {
    isStreaming = true;
    isFrozen = false;
    if (isDemoMode) {
      simulator.start(_onRawPacket);
    } else {
      await ble.sendCommand('START');
    }
    notifyListeners();
  }

  Future<void> stopStreaming() async {
    isStreaming = false;
    if (isDemoMode) {
      simulator.stop();
    } else {
      await ble.sendCommand('STOP');
    }
    notifyListeners();
  }

  void toggleFreeze() {
    isFrozen = !isFrozen;
    if (isFrozen) {
      frozenEcg = dsp.ecgDisplay.toList();
      frozenPpg = dsp.ppgDisplay.toList();
      frozenPttMarker = dsp.latestPttMarker;
    }
    notifyListeners();
  }

  Future<void> sendBeep() async {
    await ble.sendCommand('BEEP');
  }

  List<TimedSample> get visibleEcg => isFrozen ? frozenEcg : dsp.ecgDisplay.toList();
  List<TimedSample> get visiblePpg => isFrozen ? frozenPpg : dsp.ppgDisplay.toList();
  PttMarker? get visiblePttMarker => isFrozen ? frozenPttMarker : dsp.latestPttMarker;

  void _onRawPacket(Uint8List raw) {
    final packet = CardioPacket.parse(raw);
    if (packet == null) return;

    vitals = dsp.processPacket(packet, activeCalibration);
    _evaluateAlerts();
    notifyListeners();
  }

  void _evaluateAlerts() {
    String? alert;
    if (vitals.anyLeadOff) {
      alert = strings.alertLeadOff;
    } else if (!vitals.fingerDetected) {
      alert = strings.alertNoFinger;
    } else if (vitals.outOfRange) {
      alert = strings.alertOutOfRange;
    } else if (!vitals.goodSignal && dsp.ecgDisplay.length > 500) {
      alert = strings.alertBadSignal;
    }

    activeAlertMessage = alert;

    if (alert != null && buzzerAlertsEnabled && bleState == BleConnState.connected) {
      final now = DateTime.now();
      if (now.difference(_lastBuzzerAlertAt).inSeconds >= 5) {
        _lastBuzzerAlertAt = now;
        ble.sendCommand('BEEP');
      }
    }
  }

  Future<void> addCalibrationReading({
    required double pttMs,
    required double systolic,
    required double diastolic,
  }) async {
    if (activeUser == null) return;
    await db.addCalibrationPoint(CalibrationPoint(
      userId: activeUser!.id,
      pttMs: pttMs,
      systolic: systolic,
      diastolic: diastolic,
      createdAt: DateTime.now(),
    ));
    await _loadActiveUserCalibration();
  }

  Future<void> removeCalibrationPoint(int id) async {
    await db.deleteCalibrationPoint(id);
    await _loadActiveUserCalibration();
  }

  Future<bool> fitAndSaveCalibration() async {
    if (activeUser == null) return false;
    final params = CalibrationEngine.fit(
      userId: activeUser!.id,
      points: calibrationPoints,
    );
    if (params == null) return false;
    await db.saveCalibration(params);
    activeCalibration = params;
    vitals = vitals.copyWith(isCalibrated: true);
    notifyListeners();
    return true;
  }

  Future<void> clearCalibration() async {
    if (activeUser == null) return;
    await db.clearCalibrationForUser(activeUser!.id);
    await _loadActiveUserCalibration();
  }

  Future<void> saveCurrentSession() async {
    if (activeUser == null) return;
    final rec = SessionRecord(
      userId: activeUser!.id,
      userName: activeUser!.name,
      timestamp: DateTime.now(),
      hrBpm: vitals.heartRateBpm,
      spo2Percent: vitals.spo2Percent,
      pttMs: vitals.pttMs,
      hrvRmssdMs: vitals.hrvRmssdMs,
      systolicMmHg: vitals.systolicMmHg,
      diastolicMmHg: vitals.diastolicMmHg,
    );
    await db.insertSession(rec);
    sessions = await db.getSessions();
    notifyListeners();
  }

  Future<void> deleteSession(int id) async {
    await db.deleteSession(id);
    sessions = await db.getSessions();
    notifyListeners();
  }

  Future<String> exportCsv() async {
    if (sessions.isEmpty) {
      await saveCurrentSession();
    }
    return CsvExportService.exportSessions(sessions);
  }

  @override
  void dispose() {
    simulator.stop();
    _bleStateSub?.cancel();
    _bleDevicesSub?.cancel();
    _blePacketSub?.cancel();
    ble.dispose();
    super.dispose();
  }
}

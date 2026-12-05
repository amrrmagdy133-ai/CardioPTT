class VitalsSnapshot {
  final double? heartRateBpm;
  final double? spo2Percent;
  final double? pttMs;
  final double? hrvRmssdMs;
  final double? systolicMmHg;
  final double? diastolicMmHg;
  final bool leadOffPlus;
  final bool leadOffMinus;
  final bool fingerDetected;
  final bool goodSignal;
  final bool isCalibrated;
  final DateTime timestamp;

  const VitalsSnapshot({
    this.heartRateBpm,
    this.spo2Percent,
    this.pttMs,
    this.hrvRmssdMs,
    this.systolicMmHg,
    this.diastolicMmHg,
    this.leadOffPlus = false,
    this.leadOffMinus = false,
    this.fingerDetected = false,
    this.goodSignal = false,
    this.isCalibrated = false,
    required this.timestamp,
  });

  bool get anyLeadOff => leadOffPlus || leadOffMinus;

  bool get outOfRange {
    if (heartRateBpm != null && (heartRateBpm! < 45 || heartRateBpm! > 130)) {
      return true;
    }
    if (spo2Percent != null && spo2Percent! < 92) {
      return true;
    }
    if (systolicMmHg != null && (systolicMmHg! > 160 || systolicMmHg! < 85)) {
      return true;
    }
    if (diastolicMmHg != null && (diastolicMmHg! > 100 || diastolicMmHg! < 50)) {
      return true;
    }
    return false;
  }

  VitalsSnapshot copyWith({
    double? heartRateBpm,
    double? spo2Percent,
    double? pttMs,
    double? hrvRmssdMs,
    double? systolicMmHg,
    double? diastolicMmHg,
    bool? leadOffPlus,
    bool? leadOffMinus,
    bool? fingerDetected,
    bool? goodSignal,
    bool? isCalibrated,
    DateTime? timestamp,
  }) {
    return VitalsSnapshot(
      heartRateBpm: heartRateBpm ?? this.heartRateBpm,
      spo2Percent: spo2Percent ?? this.spo2Percent,
      pttMs: pttMs ?? this.pttMs,
      hrvRmssdMs: hrvRmssdMs ?? this.hrvRmssdMs,
      systolicMmHg: systolicMmHg ?? this.systolicMmHg,
      diastolicMmHg: diastolicMmHg ?? this.diastolicMmHg,
      leadOffPlus: leadOffPlus ?? this.leadOffPlus,
      leadOffMinus: leadOffMinus ?? this.leadOffMinus,
      fingerDetected: fingerDetected ?? this.fingerDetected,
      goodSignal: goodSignal ?? this.goodSignal,
      isCalibrated: isCalibrated ?? this.isCalibrated,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

class CalibrationPoint {
  final int? id;
  final int userId;
  final double pttMs;
  final double systolic;
  final double diastolic;
  final DateTime createdAt;

  CalibrationPoint({
    this.id,
    required this.userId,
    required this.pttMs,
    required this.systolic,
    required this.diastolic,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'ptt_ms': pttMs,
        'systolic': systolic,
        'diastolic': diastolic,
        'created_at': createdAt.toIso8601String(),
      };

  factory CalibrationPoint.fromMap(Map<String, dynamic> map) => CalibrationPoint(
        id: map['id'] as int?,
        userId: map['user_id'] as int,
        pttMs: (map['ptt_ms'] as num).toDouble(),
        systolic: (map['systolic'] as num).toDouble(),
        diastolic: (map['diastolic'] as num).toDouble(),
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}

class CalibrationParams {
  final int userId;
  final double sysA;
  final double sysB;
  final double diaA;
  final double diaB;
  final double sysR2;
  final double diaR2;
  final int pointCount;
  final DateTime updatedAt;

  const CalibrationParams({
    required this.userId,
    required this.sysA,
    required this.sysB,
    required this.diaA,
    required this.diaB,
    required this.sysR2,
    required this.diaR2,
    required this.pointCount,
    required this.updatedAt,
  });

  double estimateSystolic(double pttMs) => (sysA + sysB * pttMs).clamp(70.0, 220.0);
  double estimateDiastolic(double pttMs) => (diaA + diaB * pttMs).clamp(40.0, 140.0);

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'sys_a': sysA,
        'sys_b': sysB,
        'dia_a': diaA,
        'dia_b': diaB,
        'sys_r2': sysR2,
        'dia_r2': diaR2,
        'point_count': pointCount,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory CalibrationParams.fromMap(Map<String, dynamic> map) => CalibrationParams(
        userId: map['user_id'] as int,
        sysA: (map['sys_a'] as num).toDouble(),
        sysB: (map['sys_b'] as num).toDouble(),
        diaA: (map['dia_a'] as num).toDouble(),
        diaB: (map['dia_b'] as num).toDouble(),
        sysR2: (map['sys_r2'] as num).toDouble(),
        diaR2: (map['dia_r2'] as num).toDouble(),
        pointCount: map['point_count'] as int,
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );
}

class UserProfile {
  final int id;
  final String name;
  const UserProfile({required this.id, required this.name});

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        id: map['id'] as int,
        name: map['name'] as String,
      );

  @override
  bool operator ==(Object other) => identical(this, other) || (other is UserProfile && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

class SessionRecord {
  final int? id;
  final int userId;
  final String userName;
  final DateTime timestamp;
  final double? hrBpm;
  final double? spo2Percent;
  final double? pttMs;
  final double? hrvRmssdMs;
  final double? systolicMmHg;
  final double? diastolicMmHg;

  const SessionRecord({
    this.id,
    required this.userId,
    required this.userName,
    required this.timestamp,
    this.hrBpm,
    this.spo2Percent,
    this.pttMs,
    this.hrvRmssdMs,
    this.systolicMmHg,
    this.diastolicMmHg,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'user_name': userName,
        'timestamp': timestamp.toIso8601String(),
        'hr_bpm': hrBpm,
        'spo2_percent': spo2Percent,
        'ptt_ms': pttMs,
        'hrv_rmssd_ms': hrvRmssdMs,
        'systolic_mmhg': systolicMmHg,
        'diastolic_mmhg': diastolicMmHg,
      };

  factory SessionRecord.fromMap(Map<String, dynamic> map) => SessionRecord(
        id: map['id'] as int?,
        userId: map['user_id'] as int,
        userName: map['user_name'] as String,
        timestamp: DateTime.parse(map['timestamp'] as String),
        hrBpm: (map['hr_bpm'] as num?)?.toDouble(),
        spo2Percent: (map['spo2_percent'] as num?)?.toDouble(),
        pttMs: (map['ptt_ms'] as num?)?.toDouble(),
        hrvRmssdMs: (map['hrv_rmssd_ms'] as num?)?.toDouble(),
        systolicMmHg: (map['systolic_mmhg'] as num?)?.toDouble(),
        diastolicMmHg: (map['diastolic_mmhg'] as num?)?.toDouble(),
      );
}

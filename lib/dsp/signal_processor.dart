import 'dart:collection';
import 'dart:math' as math;
import '../models/packet_parser.dart';
import '../models/vitals_models.dart';
import 'biquad_filter.dart';

class TimedSample {
  final int timeUs;
  final double value;
  const TimedSample(this.timeUs, this.value);
}

class PttMarker {
  final int rPeakTimeUs;
  final int ppgFootTimeUs;
  final double pttMs;
  const PttMarker(this.rPeakTimeUs, this.ppgFootTimeUs, this.pttMs);
}

/// Real-time ECG (250 Hz) & PPG (100 Hz) DSP pipeline:
/// - ECG: 0.5-40 Hz bandpass + 50 Hz notch (Egypt mains) + Pan-Tompkins R-peak
/// - PPG: 0.5-8 Hz bandpass + max 2nd-derivative pulse foot + quality rejection
/// - PTT: PPG foot - preceding R-peak, 10-beat moving window with MAD outlier rejection
/// - HR, HRV (RMSSD), and SpO2 (Red/IR AC-DC ratio)
class SignalProcessor {
  static const double ecgFs = 250.0;
  static const double ppgFs = 100.0;
  static const int ecgStepUs = 4000;
  static const int ppgStepUs = 10000;
  static const int displayWindowEcg = 1000; // 4 seconds @ 250 Hz
  static const int displayWindowPpg = 400;  // 4 seconds @ 100 Hz

  // ECG Filters: 0.5-40 Hz Bandpass + 50 Hz Notch
  final BiquadFilter _ecgHp = BiquadFilter.highPass(ecgFs, 0.5);
  final BiquadFilter _ecgLp = BiquadFilter.lowPass(ecgFs, 40.0);
  final BiquadFilter _ecgNotch = BiquadFilter.notch(ecgFs, 50.0, q: 30.0);

  // PPG Filters: 0.5-8 Hz Bandpass
  final BiquadFilter _ppgHp = BiquadFilter.highPass(ppgFs, 0.5);
  final BiquadFilter _ppgLp = BiquadFilter.lowPass(ppgFs, 8.0);

  // Display ring buffers (time-aligned)
  final ListQueue<TimedSample> ecgDisplay = ListQueue<TimedSample>();
  final ListQueue<TimedSample> ppgDisplay = ListQueue<TimedSample>();

  // Pan-Tompkins state
  final List<double> _ecgHist = List<double>.filled(5, 0.0);
  final ListQueue<double> _mwiBuf = ListQueue<double>();
  static const int _mwiWindow = 38; // 150 ms @ 250 Hz
  double _mwiSum = 0.0;
  double _spki = 0.0;
  double _npki = 0.0;
  double _prevMwi = 0.0;
  double _prevPrevMwi = 0.0;
  int _lastRPeakUs = -1;
  final ListQueue<int> _pendingRPeaksUs = ListQueue<int>();

  // R-R intervals (ms) & PTT beats (ms)
  final ListQueue<double> _rrIntervalsMs = ListQueue<double>();
  final ListQueue<double> _pttWindowMs = ListQueue<double>();
  PttMarker? latestPttMarker;

  // SpO2 raw sliding buffers (1.5 s = 150 samples @ 100 Hz)
  final ListQueue<double> _rawIrBuf = ListQueue<double>();
  final ListQueue<double> _rawRedBuf = ListQueue<double>();
  double? _smoothedSpo2;

  // Current metrics
  double? heartRateBpm;
  double? hrvRmssdMs;
  double? pttMs;
  double? spo2Percent;
  bool leadOffPlus = false;
  bool leadOffMinus = false;
  bool fingerDetected = false;
  bool goodSignal = false;

  void reset() {
    _ecgHp.reset();
    _ecgLp.reset();
    _ecgNotch.reset();
    _ppgHp.reset();
    _ppgLp.reset();
    ecgDisplay.clear();
    ppgDisplay.clear();
    _mwiBuf.clear();
    _mwiSum = 0.0;
    _spki = 0.0;
    _npki = 0.0;
    _prevMwi = 0.0;
    _prevPrevMwi = 0.0;
    _lastRPeakUs = -1;
    _pendingRPeaksUs.clear();
    _rrIntervalsMs.clear();
    _pttWindowMs.clear();
    _rawIrBuf.clear();
    _rawRedBuf.clear();
    _smoothedSpo2 = null;
    latestPttMarker = null;
    heartRateBpm = null;
    hrvRmssdMs = null;
    pttMs = null;
    spo2Percent = null;
    goodSignal = false;
  }

  VitalsSnapshot processPacket(CardioPacket packet, CalibrationParams? calibration) {
    leadOffPlus = packet.leadOffPlus;
    leadOffMinus = packet.leadOffMinus;

    // 1. Process ECG samples (250 Hz)
    for (var i = 0; i < packet.ecgSamples.length; i++) {
      final tUs = packet.timestampUs + i * ecgStepUs;
      final centered = (packet.ecgSamples[i] - 2048).toDouble();
      final filtered = (leadOffPlus || leadOffMinus)
          ? 0.0
          : _ecgNotch.process(_ecgLp.process(_ecgHp.process(centered)));

      ecgDisplay.addLast(TimedSample(tUs, filtered));
      if (ecgDisplay.length > displayWindowEcg) {
        ecgDisplay.removeFirst();
      }

      if (!(leadOffPlus || leadOffMinus)) {
        _runPanTompkins(tUs, filtered);
      }
    }

    // 2. Process PPG samples (100 Hz)
    for (var j = 0; j < packet.irSamples.length; j++) {
      final tUs = packet.timestampUs + j * ppgStepUs;
      final rawIr = packet.irSamples[j].toDouble();
      final rawRed = packet.redSamples[j].toDouble();

      _rawIrBuf.addLast(rawIr);
      _rawRedBuf.addLast(rawRed);
      if (_rawIrBuf.length > 150) {
        _rawIrBuf.removeFirst();
        _rawRedBuf.removeFirst();
      }

      // Invert IR so systolic pulse rises upward on the monitor
      final filteredPpg = _ppgLp.process(_ppgHp.process(-rawIr));
      ppgDisplay.addLast(TimedSample(tUs, filteredPpg));
      if (ppgDisplay.length > displayWindowPpg) {
        ppgDisplay.removeFirst();
      }
    }

    // 3. Finger detection & SpO2 calculation
    _updateSpo2AndFinger();

    // 4. Match pending R-peaks with PPG pulse feet for PTT
    _matchPttBeats();

    // 5. Signal quality check
    goodSignal = !(leadOffPlus || leadOffMinus) &&
        fingerDetected &&
        heartRateBpm != null &&
        pttMs != null;

    // 6. Estimate BP if calibrated
    double? sys;
    double? dia;
    final calibrated = calibration != null;
    if (calibrated && pttMs != null) {
      sys = calibration.estimateSystolic(pttMs!);
      dia = calibration.estimateDiastolic(pttMs!);
    }

    return VitalsSnapshot(
      heartRateBpm: heartRateBpm,
      spo2Percent: spo2Percent,
      pttMs: pttMs,
      hrvRmssdMs: hrvRmssdMs,
      systolicMmHg: sys,
      diastolicMmHg: dia,
      leadOffPlus: leadOffPlus,
      leadOffMinus: leadOffMinus,
      fingerDetected: fingerDetected,
      goodSignal: goodSignal,
      isCalibrated: calibrated,
      timestamp: DateTime.now(),
    );
  }

  void _runPanTompkins(int tUs, double x) {
    // 5-point derivative
    final deriv = (2.0 * x + _ecgHist[0] - _ecgHist[2] - 2.0 * _ecgHist[3]) / 8.0;
    for (var k = 4; k > 0; k--) {
      _ecgHist[k] = _ecgHist[k - 1];
    }
    _ecgHist[0] = x;

    // Squaring
    final sq = deriv * deriv;

    // Moving window integration (150 ms)
    _mwiBuf.addLast(sq);
    _mwiSum += sq;
    if (_mwiBuf.length > _mwiWindow) {
      _mwiSum -= _mwiBuf.removeFirst();
    }
    final mwi = _mwiSum / _mwiBuf.length;

    // Peak detection on MWI
    if (_prevMwi > _prevPrevMwi && _prevMwi > mwi) {
      final threshold = _npki + 0.25 * (_spki - _npki);
      final refractoryOk = _lastRPeakUs < 0 || (tUs - _lastRPeakUs) > 240000; // 240 ms

      if (_prevMwi > threshold && _prevMwi > 40.0 && refractoryOk) {
        _spki = 0.125 * _prevMwi + 0.875 * _spki;

        // Refine exact R-peak timestamp in recent filtered ECG (last 180 ms)
        final refinedRUs = _findLocalEcgPeak(tUs - 180000, tUs);
        if (_lastRPeakUs > 0) {
          final rrMs = (refinedRUs - _lastRPeakUs) / 1000.0;
          if (rrMs >= 300.0 && rrMs <= 2000.0) {
            _rrIntervalsMs.addLast(rrMs);
            if (_rrIntervalsMs.length > 20) _rrIntervalsMs.removeFirst();
            _updateHrAndHrv();
          }
        }
        _lastRPeakUs = refinedRUs;
        _pendingRPeaksUs.addLast(refinedRUs);
        if (_pendingRPeaksUs.length > 8) _pendingRPeaksUs.removeFirst();
      } else {
        _npki = 0.125 * _prevMwi + 0.875 * _npki;
      }
    }

    _prevPrevMwi = _prevMwi;
    _prevMwi = mwi;
  }

  int _findLocalEcgPeak(int startUs, int endUs) {
    int bestUs = endUs;
    double bestVal = -double.infinity;
    for (final s in ecgDisplay) {
      if (s.timeUs >= startUs && s.timeUs <= endUs) {
        if (s.value > bestVal) {
          bestVal = s.value;
          bestUs = s.timeUs;
        }
      }
    }
    return bestUs;
  }

  void _updateHrAndHrv() {
    if (_rrIntervalsMs.isEmpty) return;
    final list = _rrIntervalsMs.toList();
    final recent = list.length > 8 ? list.sublist(list.length - 8) : list;
    final meanRr = recent.reduce((a, b) => a + b) / recent.length;
    heartRateBpm = (60000.0 / meanRr).clamp(30.0, 220.0);

    if (list.length >= 3) {
      double sumSqDiff = 0.0;
      for (var i = 1; i < list.length; i++) {
        final d = list[i] - list[i - 1];
        sumSqDiff += d * d;
      }
      hrvRmssdMs = math.sqrt(sumSqDiff / (list.length - 1));
    }
  }

  void _updateSpo2AndFinger() {
    if (_rawIrBuf.length < 30) {
      fingerDetected = false;
      return;
    }

    final irList = _rawIrBuf.toList();
    final redList = _rawRedBuf.toList();
    final dcIr = irList.reduce((a, b) => a + b) / irList.length;
    final dcRed = redList.reduce((a, b) => a + b) / redList.length;

    // Typical MAX30102 finger-on IR DC is > 50,000
    fingerDetected = dcIr > 50000.0;
    if (!fingerDetected) {
      spo2Percent = null;
      _smoothedSpo2 = null;
      return;
    }

    if (_rawIrBuf.length < 100 || dcRed <= 0) return;

    double sumSqIr = 0.0;
    double sumSqRed = 0.0;
    for (var i = 0; i < irList.length; i++) {
      final dIr = irList[i] - dcIr;
      final dRed = redList[i] - dcRed;
      sumSqIr += dIr * dIr;
      sumSqRed += dRed * dRed;
    }
    final rmsIr = math.sqrt(sumSqIr / irList.length);
    final rmsRed = math.sqrt(sumSqRed / redList.length);

    if (rmsIr < 1.0) return;

    final ratioR = (rmsRed / dcRed) / (rmsIr / dcIr);
    final rawSpo2 = (110.0 - 25.0 * ratioR).clamp(70.0, 100.0);
    _smoothedSpo2 = _smoothedSpo2 == null
        ? rawSpo2
        : (0.2 * rawSpo2 + 0.8 * _smoothedSpo2!);
    spo2Percent = _smoothedSpo2;
  }

  void _matchPttBeats() {
    if (!fingerDetected || ppgDisplay.length < 20 || _pendingRPeaksUs.isEmpty) {
      return;
    }

    final latestPpgUs = ppgDisplay.last.timeUs;
    final ppgList = ppgDisplay.toList();

    while (_pendingRPeaksUs.isNotEmpty) {
      final rUs = _pendingRPeaksUs.first;
      // Wait until we have 450 ms of PPG data after this R-peak
      if (latestPpgUs < rUs + 450000) break;
      _pendingRPeaksUs.removeFirst();

      final winStart = rUs + 80000;  // 80 ms
      final winEnd = rUs + 450000;   // 450 ms

      final segment = <TimedSample>[];
      for (final s in ppgList) {
        if (s.timeUs >= winStart && s.timeUs <= winEnd) {
          segment.add(s);
        }
      }
      if (segment.length < 8) continue;

      // Find systolic peak & trough for quality check
      int peakIdx = 0;
      double maxVal = -double.infinity;
      double minVal = double.infinity;
      for (var i = 0; i < segment.length; i++) {
        if (segment[i].value > maxVal) {
          maxVal = segment[i].value;
          peakIdx = i;
        }
        if (segment[i].value < minVal) {
          minVal = segment[i].value;
        }
      }

      // Reject noisy/flat beats
      final amplitude = maxVal - minVal;
      if (amplitude < 15.0 || peakIdx < 2) continue;

      // Maximum second derivative (d2y/dt2) before systolic peak = pulse foot
      int footIdx = 1;
      double maxD2 = -double.infinity;
      for (var i = 1; i < peakIdx; i++) {
        final d2 = segment[i + 1].value - 2.0 * segment[i].value + segment[i - 1].value;
        if (d2 > maxD2) {
          maxD2 = d2;
          footIdx = i;
        }
      }

      final footUs = segment[footIdx].timeUs;
      final beatPttMs = (footUs - rUs) / 1000.0;

      if (beatPttMs >= 100.0 && beatPttMs <= 450.0) {
        _pttWindowMs.addLast(beatPttMs);
        if (_pttWindowMs.length > 10) _pttWindowMs.removeFirst();
        latestPttMarker = PttMarker(rUs, footUs, beatPttMs);
        pttMs = _robustMean(_pttWindowMs.toList());
      }
    }
  }

  /// Moving average over up to 10 beats, discarding outliers via MAD.
  double _robustMean(List<double> values) {
    if (values.length <= 2) {
      return values.reduce((a, b) => a + b) / values.length;
    }
    final sorted = List<double>.from(values)..sort();
    final median = sorted[sorted.length ~/ 2];
    final absDevs = sorted.map((v) => (v - median).abs()).toList()..sort();
    final mad = absDevs[absDevs.length ~/ 2];
    final limit = math.max(25.0, 2.5 * mad);

    final inliers = values.where((v) => (v - median).abs() <= limit).toList();
    if (inliers.isEmpty) return median;
    return inliers.reduce((a, b) => a + b) / inliers.length;
  }
}

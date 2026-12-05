import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

/// Synthesizes realistic time-aligned ECG (250 Hz) + PPG (100 Hz) binary packets
/// matching the exact ESP32 CardioPTT BLE packet format so users can test UI/DSP
/// before connecting hardware.
class DemoSimulator {
  Timer? _timer;
  int _simTimeUs = 0;
  final math.Random _rng = math.Random(42);
  bool get isRunning => _timer != null;

  void start(void Function(Uint8List packet) onPacket) {
    stop();
    _simTimeUs = 0;
    // 10 ECG samples @ 250 Hz = 40 ms per batch
    _timer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      final packet = _generateBatch(_simTimeUs);
      _simTimeUs += 40000;
      onPacket(packet);
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Uint8List _generateBatch(int startUs) {
    const nEcg = 10;
    const mPpg = 4;
    const totalLen = 7 + nEcg * 2 + mPpg * 4 + mPpg * 4;
    final bytes = Uint8List(totalLen);
    final bd = ByteData.sublistView(bytes);

    bd.setUint32(0, startUs, Endian.little);
    bd.setUint8(4, 0x04); // streaming=1, LO+=0, LO-=0
    bd.setUint8(5, nEcg);
    bd.setUint8(6, mPpg);

    var offset = 7;

    // Realistic ~75 bpm with slight respiratory sinus arrhythmia (HRV)
    for (var i = 0; i < nEcg; i++) {
      final t = (startUs + i * 4000) / 1e6;
      final ecg = _syntheticEcg(t);
      final adc = (2048 + ecg + (_rng.nextDouble() - 0.5) * 14).round().clamp(0, 4095);
      bd.setInt16(offset, adc, Endian.little);
      offset += 2;
    }

    // PPG delayed by ~230 ms (PTT) after R-peak, inverted raw absorption
    for (var j = 0; j < mPpg; j++) {
      final t = (startUs + j * 10000) / 1e6;
      final pulse = _syntheticPpg(t - 0.230);
      final ir = (115000 - pulse * 1400 + (_rng.nextDouble() - 0.5) * 15).round();
      // Ratio R ~ 0.48 -> SpO2 ~ 98%
      final red = (95000 - pulse * 555 + (_rng.nextDouble() - 0.5) * 12).round();
      bd.setUint32(offset, ir, Endian.little);
      offset += 4;
      // Store red after all IR samples
      final redOffset = 7 + nEcg * 2 + mPpg * 4 + j * 4;
      bd.setUint32(redOffset, red, Endian.little);
    }

    return bytes;
  }

  double _syntheticEcg(double t) {
    // Heartbeat period ~0.80 s with gentle HRV modulation
    final modT = t + 0.018 * math.sin(2.0 * math.pi * 0.22 * t);
    final phase = modT % 0.80;
    double v = 0.0;
    // P wave
    v += 65.0 * math.exp(-math.pow((phase - 0.16) / 0.025, 2));
    // Q wave
    v -= 70.0 * math.exp(-math.pow((phase - 0.245) / 0.008, 2));
    // R peak
    v += 780.0 * math.exp(-math.pow((phase - 0.265) / 0.010, 2));
    // S wave
    v -= 140.0 * math.exp(-math.pow((phase - 0.285) / 0.009, 2));
    // T wave
    v += 160.0 * math.exp(-math.pow((phase - 0.46) / 0.045, 2));
    return v;
  }

  double _syntheticPpg(double t) {
    final modT = (t < 0 ? t + 10.0 : t) + 0.018 * math.sin(2.0 * math.pi * 0.22 * t);
    final phase = modT % 0.80;
    // Systolic upstroke starting near 0.265, peaking at 0.36, dicrotic notch at 0.49
    final sys = 1.0 * math.exp(-math.pow((phase - 0.365) / 0.075, 2));
    final dia = 0.38 * math.exp(-math.pow((phase - 0.54) / 0.095, 2));
    return sys + dia;
  }
}

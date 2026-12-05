import 'dart:math' as math;

/// Direct Form II Transposed 2nd-order IIR Biquad filter.
class BiquadFilter {
  final double b0, b1, b2, a1, a2;
  double _z1 = 0.0;
  double _z2 = 0.0;

  BiquadFilter(this.b0, this.b1, this.b2, this.a1, this.a2);

  factory BiquadFilter.lowPass(double sampleRate, double cutoffHz, {double q = 0.70710678}) {
    final w0 = 2.0 * math.pi * cutoffHz / sampleRate;
    final cosW0 = math.cos(w0);
    final alpha = math.sin(w0) / (2.0 * q);
    final a0 = 1.0 + alpha;
    return BiquadFilter(
      ((1.0 - cosW0) / 2.0) / a0,
      (1.0 - cosW0) / a0,
      ((1.0 - cosW0) / 2.0) / a0,
      (-2.0 * cosW0) / a0,
      (1.0 - alpha) / a0,
    );
  }

  factory BiquadFilter.highPass(double sampleRate, double cutoffHz, {double q = 0.70710678}) {
    final w0 = 2.0 * math.pi * cutoffHz / sampleRate;
    final cosW0 = math.cos(w0);
    final alpha = math.sin(w0) / (2.0 * q);
    final a0 = 1.0 + alpha;
    return BiquadFilter(
      ((1.0 + cosW0) / 2.0) / a0,
      (-(1.0 + cosW0)) / a0,
      ((1.0 + cosW0) / 2.0) / a0,
      (-2.0 * cosW0) / a0,
      (1.0 - alpha) / a0,
    );
  }

  /// 50 Hz notch filter (Egypt mains frequency).
  factory BiquadFilter.notch(double sampleRate, double notchHz, {double q = 30.0}) {
    final w0 = 2.0 * math.pi * notchHz / sampleRate;
    final cosW0 = math.cos(w0);
    final alpha = math.sin(w0) / (2.0 * q);
    final a0 = 1.0 + alpha;
    return BiquadFilter(
      1.0 / a0,
      (-2.0 * cosW0) / a0,
      1.0 / a0,
      (-2.0 * cosW0) / a0,
      (1.0 - alpha) / a0,
    );
  }

  double process(double x) {
    final y = b0 * x + _z1;
    _z1 = b1 * x - a1 * y + _z2;
    _z2 = b2 * x - a2 * y;
    return y;
  }

  void reset() {
    _z1 = 0.0;
    _z2 = 0.0;
  }
}

import '../models/vitals_models.dart';

/// Ordinary Least Squares linear regression: BP = a + b * PTT
class CalibrationEngine {
  static CalibrationParams? fit({
    required int userId,
    required List<CalibrationPoint> points,
  }) {
    if (points.length < 3) return null;

    final xs = points.map((p) => p.pttMs).toList();
    final ysSys = points.map((p) => p.systolic).toList();
    final ysDia = points.map((p) => p.diastolic).toList();

    final sysFit = _ols(xs, ysSys);
    final diaFit = _ols(xs, ysDia);
    if (sysFit == null || diaFit == null) return null;

    return CalibrationParams(
      userId: userId,
      sysA: sysFit.$1,
      sysB: sysFit.$2,
      diaA: diaFit.$1,
      diaB: diaFit.$2,
      sysR2: sysFit.$3,
      diaR2: diaFit.$3,
      pointCount: points.length,
      updatedAt: DateTime.now(),
    );
  }

  static (double a, double b, double r2)? _ols(List<double> x, List<double> y) {
    final n = x.length;
    if (n < 2) return null;

    final meanX = x.reduce((a, b) => a + b) / n;
    final meanY = y.reduce((a, b) => a + b) / n;

    double sxx = 0.0;
    double sxy = 0.0;
    double syy = 0.0;
    for (var i = 0; i < n; i++) {
      final dx = x[i] - meanX;
      final dy = y[i] - meanY;
      sxx += dx * dx;
      sxy += dx * dy;
      syy += dy * dy;
    }

    if (sxx.abs() < 1e-9) return null;

    final b = sxy / sxx;
    final a = meanY - b * meanX;

    double ssRes = 0.0;
    for (var i = 0; i < n; i++) {
      final pred = a + b * x[i];
      final err = y[i] - pred;
      ssRes += err * err;
    }
    final r2 = syy.abs() < 1e-9 ? 1.0 : (1.0 - (ssRes / syy)).clamp(0.0, 1.0);
    return (a, b, r2);
  }
}

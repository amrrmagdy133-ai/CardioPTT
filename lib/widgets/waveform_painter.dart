import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../dsp/signal_processor.dart';
import '../theme/app_theme.dart';

class WaveformPanel extends StatelessWidget {
  final List<TimedSample> ecgSamples;
  final List<TimedSample> ppgSamples;
  final PttMarker? pttMarker;
  final bool isFrozen;

  const WaveformPanel({
    super.key,
    required this.ecgSamples,
    required this.ppgSamples,
    required this.pttMarker,
    required this.isFrozen,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CardioColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CardioColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: MedicalWaveformPainter(
                ecgSamples: ecgSamples,
                ppgSamples: ppgSamples,
                pttMarker: pttMarker,
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 12,
            child: _WaveBadge(label: 'ECG  250 Hz', color: CardioColors.ecg),
          ),
          Positioned(
            top: 10,
            right: 12,
            child: Row(
              children: [
                if (pttMarker != null)
                  _WaveBadge(
                    label: 'PTT ${pttMarker!.pttMs.toStringAsFixed(0)} ms',
                    color: CardioColors.bp,
                  ),
                if (isFrozen) ...[
                  const SizedBox(width: 6),
                  const _WaveBadge(label: 'FROZEN', color: CardioColors.warning),
                ],
              ],
            ),
          ),
          Positioned(
            left: 12,
            top: 0,
            bottom: 0,
            child: Align(
              alignment: const Alignment(-1.0, 0.08),
              child: _WaveBadge(label: 'PPG  100 Hz', color: CardioColors.ppg),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaveBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _WaveBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: CardioColors.background.withOpacity(0.85),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class MedicalWaveformPainter extends CustomPainter {
  final List<TimedSample> ecgSamples;
  final List<TimedSample> ppgSamples;
  final PttMarker? pttMarker;

  MedicalWaveformPainter({
    required this.ecgSamples,
    required this.ppgSamples,
    required this.pttMarker,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawGrid(canvas, size);

    final midY = size.height * 0.5;
    final dividerPaint = Paint()
      ..color = CardioColors.border
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), dividerPaint);

    // Time window = 4 seconds (4,000,000 us) aligned to latest sample
    int latestUs = 0;
    if (ecgSamples.isNotEmpty) latestUs = math.max(latestUs, ecgSamples.last.timeUs);
    if (ppgSamples.isNotEmpty) latestUs = math.max(latestUs, ppgSamples.last.timeUs);
    if (latestUs == 0) return;

    const int spanUs = 4000000;
    final int startUs = latestUs - spanUs;

    double timeToX(int tUs) => ((tUs - startUs) / spanUs) * size.width;

    // Draw ECG in top half
    _drawTrace(
      canvas: canvas,
      samples: ecgSamples,
      timeToX: timeToX,
      topY: 28,
      bottomY: midY - 12,
      color: CardioColors.ecg,
    );

    // Draw PPG in bottom half
    _drawTrace(
      canvas: canvas,
      samples: ppgSamples,
      timeToX: timeToX,
      topY: midY + 26,
      bottomY: size.height - 14,
      color: CardioColors.ppg,
    );

    // Draw dashed PTT marker between R-peak and PPG foot
    if (pttMarker != null &&
        pttMarker!.rPeakTimeUs >= startUs &&
        pttMarker!.ppgFootTimeUs <= latestUs) {
      final rx = timeToX(pttMarker!.rPeakTimeUs).clamp(0.0, size.width);
      final fx = timeToX(pttMarker!.ppgFootTimeUs).clamp(0.0, size.width);

      final dashPaint = Paint()
        ..color = CardioColors.bp.withOpacity(0.9)
        ..strokeWidth = 1.5;

      // Vertical dashed line at R-peak
      _drawDashedLine(canvas, Offset(rx, 24), Offset(rx, size.height - 12), dashPaint);
      // Vertical dashed line at PPG foot
      _drawDashedLine(canvas, Offset(fx, midY - 8), Offset(fx, size.height - 12), dashPaint);
      // Horizontal PTT connector bracket
      final bracketY = midY;
      canvas.drawLine(Offset(rx, bracketY), Offset(fx, bracketY), dashPaint..strokeWidth = 2.2);
      canvas.drawCircle(Offset(rx, bracketY), 3.5, Paint()..color = CardioColors.ecg);
      canvas.drawCircle(Offset(fx, bracketY), 3.5, Paint()..color = CardioColors.ppg);
    }
  }

  void _drawGrid(Canvas canvas, Size size) {
    final minorPaint = Paint()
      ..color = CardioColors.gridMinor
      ..strokeWidth = 0.7;
    final majorPaint = Paint()
      ..color = CardioColors.gridMajor
      ..strokeWidth = 1.1;

    const double minorStep = 16.0;
    for (double x = 0; x <= size.width; x += minorStep) {
      final isMajor = ((x / minorStep).round() % 5) == 0;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), isMajor ? majorPaint : minorPaint);
    }
    for (double y = 0; y <= size.height; y += minorStep) {
      final isMajor = ((y / minorStep).round() % 5) == 0;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), isMajor ? majorPaint : minorPaint);
    }
  }

  void _drawTrace({
    required Canvas canvas,
    required List<TimedSample> samples,
    required double Function(int) timeToX,
    required double topY,
    required double bottomY,
    required Color color,
  }) {
    if (samples.length < 2) return;

    double minV = double.infinity;
    double maxV = -double.infinity;
    for (final s in samples) {
      if (s.value < minV) minV = s.value;
      if (s.value > maxV) maxV = s.value;
    }
    final range = math.max(maxV - minV, 10.0);
    final h = bottomY - topY;

    final path = Path();
    for (var i = 0; i < samples.length; i++) {
      final x = timeToX(samples[i].timeUs);
      final norm = (samples[i].value - minV) / range;
      final y = bottomY - norm * h;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    // Subtle glow
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withOpacity(0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Crisp trace
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const dashLen = 5.0;
    const gapLen = 4.0;
    final dist = (p2 - p1).distance;
    final dir = (p2 - p1) / dist;
    double covered = 0;
    while (covered < dist) {
      final start = p1 + dir * covered;
      final end = p1 + dir * math.min(covered + dashLen, dist);
      canvas.drawLine(start, end, paint);
      covered += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant MedicalWaveformPainter oldDelegate) => true;
}

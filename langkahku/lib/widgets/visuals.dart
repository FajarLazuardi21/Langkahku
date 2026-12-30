import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme/langkah_theme.dart';
import '../utils/format.dart';

/// Peta jalur GPS bergaya ilustratif, lembut, dan sepenuhnya offline.
class RouteMapPainter extends CustomPainter {
  const RouteMapPainter({
    required this.palette,
    required this.progress,
    required this.active,
  });

  final LangkahPalette palette;
  final double progress;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = palette;

    // Dasar peta
    canvas.drawRect(Offset.zero & size, Paint()..color = p.mapBase);

    // Taman & ruang hijau lembut
    final park = Paint()..color = p.mapPark;
    canvas.drawOval(
      Rect.fromLTWH(-w * 0.12, h * 0.34, w * 0.48, h * 0.62),
      park,
    );
    canvas.drawOval(
      Rect.fromLTWH(w * 0.62, -h * 0.18, w * 0.48, h * 0.58),
      park,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.36, h * 0.56, w * 0.32, h * 0.32),
        const Radius.circular(28),
      ),
      park,
    );

    // Aliran air / kanal
    final water = Paint()
      ..color = p.mapWater
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round;
    final river = Path()
      ..moveTo(-10, h * 0.18)
      ..cubicTo(w * 0.24, h * 0.30, w * 0.32, h * 0.06, w * 0.56, h * 0.14)
      ..cubicTo(w * 0.76, h * 0.22, w * 0.86, h * 0.08, w + 10, h * 0.12);
    canvas.drawPath(river, water);

    // Jalan-jalan lembut
    final road = Paint()
      ..color = p.mapRoad
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final smallRoad = Paint()
      ..color = p.mapRoad
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(
      Path()
        ..moveTo(w * 0.04, h * 0.86)
        ..cubicTo(w * 0.30, h * 0.72, w * 0.48, h * 0.88, w * 0.96, h * 0.66),
      road,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.26, -10)
        ..cubicTo(w * 0.30, h * 0.35, w * 0.20, h * 0.64, w * 0.32, h + 10),
      road,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-10, h * 0.52)
        ..cubicTo(w * 0.36, h * 0.44, w * 0.62, h * 0.54, w + 10, h * 0.40),
      road,
    );
    canvas.drawLine(Offset(w * 0.72, -10), Offset(w * 0.66, h + 10), smallRoad);
    canvas.drawLine(Offset(w * 0.46, -10), Offset(w * 0.52, h + 10), smallRoad);

    // Jalur rute utama
    final route = Path()
      ..moveTo(w * 0.14, h * 0.82)
      ..cubicTo(w * 0.24, h * 0.68, w * 0.18, h * 0.52, w * 0.34, h * 0.46)
      ..cubicTo(w * 0.50, h * 0.40, w * 0.48, h * 0.64, w * 0.62, h * 0.54)
      ..cubicTo(w * 0.74, h * 0.46, w * 0.66, h * 0.30, w * 0.82, h * 0.24);

    // Bayangan jalur
    canvas.drawPath(
      route,
      Paint()
        ..color = p.primary.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..strokeCap = StrokeCap.round,
    );
    // Jalur penuh (belum dilalui)
    canvas.drawPath(
      route,
      Paint()
        ..color = p.primary.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // Bagian jalur yang sudah ditempuh
    final metrics = route.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final total = metrics.fold<double>(0, (s, m) => s + m.length);
      double remaining = total * progress.clamp(0.0, 1.0);
      Offset? head;
      for (final metric in metrics) {
        if (remaining <= 0) break;
        final take = min(remaining, metric.length);
        final segment = metric.extractPath(0, take);
        canvas.drawPath(
          segment,
          Paint()
            ..color = p.primary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        );
        head = metric.getTangentForOffset(take)?.position;
        remaining -= take;
      }

      // Titik awal
      final start = Offset(w * 0.14, h * 0.82);
      canvas.drawCircle(start, 9, Paint()..color = p.surface);
      canvas.drawCircle(start, 4.5, Paint()..color = p.primary);

      // Titik posisi saat ini
      final pos = head ?? start;
      if (active) {
        canvas.drawCircle(
          pos,
          17,
          Paint()..color = p.primary.withValues(alpha: 0.18),
        );
      }
      canvas.drawCircle(pos, 10, Paint()..color = p.surface);
      canvas.drawCircle(pos, 6, Paint()..color = p.primary);
    }
  }

  @override
  bool shouldRepaint(covariant RouteMapPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.active != active ||
      oldDelegate.palette != palette;
}

/// Grafik batang 7 hari untuk ringkasan tidur & utang tidur.
class SleepBarChart extends StatelessWidget {
  const SleepBarChart({
    super.key,
    required this.nights,
    required this.targetHours,
    required this.palette,
  });

  final List<SleepNight> nights;
  final double targetHours;
  final LangkahPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final maxHours = max(
      targetHours + 1.2,
      nights.fold<double>(0, (m, n) => max(m, n.hours)) + 0.6,
    );
    final chartHeight = 112.0;

    return Column(
      children: [
        Stack(
          children: [
            // Garis target putus-putus
            Positioned(
              left: 0,
              right: 0,
              bottom: chartHeight * (targetHours / maxHours) + 20,
              child: Row(
                children: [
                  for (int i = 0; i < 40; i++) ...[
                    Expanded(
                      child: Container(
                        height: 1.5,
                        color: p.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                ],
              ),
            ),
            SizedBox(
              height: chartHeight + 24,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (int i = 0; i < nights.length; i++) ...[
                    if (i > 0) const Spacer(),
                    _SleepBar(
                      night: nights[i],
                      ratio: (nights[i].hours / maxHours).clamp(0.05, 1.0),
                      height: chartHeight,
                      highlighted: i == nights.length - 1,
                      palette: p,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (int i = 0; i < nights.length; i++) ...[
              if (i > 0) const Spacer(),
              SizedBox(
                width: 26,
                child: Text(
                  nights[i].day,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: i == nights.length - 1 ? p.text : p.muted,
                    fontSize: 11.5,
                    fontWeight: i == nights.length - 1 ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 14, height: 2, color: p.primary.withValues(alpha: 0.5)),
            const SizedBox(width: 7),
            Text(
              'Target ${fmtHours(targetHours)} per malam',
              style: TextStyle(color: p.muted, fontSize: 11.5),
            ),
          ],
        ),
      ],
    );
  }
}

class _SleepBar extends StatelessWidget {
  const _SleepBar({
    required this.night,
    required this.ratio,
    required this.height,
    required this.highlighted,
    required this.palette,
  });

  final SleepNight night;
  final double ratio;
  final double height;
  final bool highlighted;
  final LangkahPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final barHeight = height * ratio;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          highlighted ? fmtHours(night.hours) : '',
          style: TextStyle(
            color: p.primary,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: 26,
          height: barHeight,
          decoration: BoxDecoration(
            color: highlighted ? p.primary : p.primarySoft,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
          ),
        ),
      ],
    );
  }
}

/// Sparkline 14 hari untuk kartu Insight.
class InsightSparkline extends StatelessWidget {
  const InsightSparkline({
    super.key,
    required this.values,
    required this.palette,
  });

  final List<double> values;
  final LangkahPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final maxVal = values.fold<double>(0, (m, v) => m > v ? m : v) + 0.4;
    return SizedBox(
      height: 46,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < values.length; i++) ...[
            if (i > 0) const Spacer(),
            Expanded(
              child: Container(
                height: (values[i] / maxVal * 42).clamp(6.0, 42.0),
                decoration: BoxDecoration(
                  color: i >= values.length - 3
                      ? p.indigoFg.withValues(alpha: 0.85)
                      : p.indigoFg.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

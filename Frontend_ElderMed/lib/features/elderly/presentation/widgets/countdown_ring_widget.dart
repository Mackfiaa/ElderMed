import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';

/// Precision symmetrical 15-minute circular countdown ring using [CustomPainter].
class CountdownRingWidget extends StatelessWidget {
  const CountdownRingWidget({
    super.key,
    required this.remainingSeconds,
    this.totalSeconds = 900,
    this.size = 216,
    this.isCompletedOnTime = false,
    this.isMissed = false,
  });

  final int remainingSeconds;
  final int totalSeconds;
  final double size;
  final bool isCompletedOnTime;
  final bool isMissed;

  String get _formattedTime {
    final safe = remainingSeconds.clamp(0, totalSeconds);
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final progress = isCompletedOnTime
        ? 1.0
        : isMissed
            ? 0.0
            : (remainingSeconds.clamp(0, totalSeconds) / totalSeconds);

    final Color activeColor = isCompletedOnTime
        ? AppColors.safeAccent
        : isMissed
            ? AppColors.dangerAccent
            : remainingSeconds <= 300
                ? AppColors.cautionAccent
                : AppColors.primary;

    final Color centerBg = isCompletedOnTime
        ? AppColors.safeBg
        : isMissed
            ? AppColors.dangerBg
            : AppColors.softBlueBg;

    final String statusCaption = isCompletedOnTime
        ? 'TEPAT WAKTU'
        : isMissed
            ? 'TERLEWAT'
            : 'SISA WAKTU';

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PrecisionCountdownPainter(
          progress: progress,
          activeColor: activeColor,
          trackColor: AppColors.border,
          centerBgColor: centerBg,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  statusCaption,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: activeColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isCompletedOnTime ? 'SELESAI' : _formattedTime,
                  style: TextStyle(
                    fontSize: isCompletedOnTime ? 28 : 40,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isCompletedOnTime
                      ? 'Tercatat ON TIME'
                      : isMissed
                          ? 'Melewati 15 Menit'
                          : 'Batas 15 Menit',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrecisionCountdownPainter extends CustomPainter {
  _PrecisionCountdownPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
    required this.centerBgColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;
  final Color centerBgColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = math.min(size.width, size.height) / 2;
    const strokeWidth = 14.0;
    final ringRadius = outerRadius - strokeWidth - 6;

    // 1. Subtle outer decorative ring
    final haloPaint = Paint()
      ..color = activeColor.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, outerRadius - 2, haloPaint);

    // 2. Clean inner soft surface
    final innerFillPaint = Paint()
      ..color = centerBgColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, ringRadius - strokeWidth / 2 - 4, innerFillPaint);

    // 3. Full symmetrical background track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, ringRadius, trackPaint);

    // 4. 12 symmetrical subtle clock-like minute marks around the ring
    final tickPaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.25)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final angle = -math.pi / 2 + (i * (2 * math.pi / 12));
      final p1 = Offset(
        center.dx + math.cos(angle) * (ringRadius + strokeWidth / 2 + 2),
        center.dy + math.sin(angle) * (ringRadius + strokeWidth / 2 + 2),
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * (ringRadius + strokeWidth / 2 + 6),
        center.dy + math.sin(angle) * (ringRadius + strokeWidth / 2 + 6),
      );
      canvas.drawLine(p1, p2, tickPaint);
    }

    // 5. Crisp active sweep progress arc starting cleanly at 12 o'clock
    if (progress > 0) {
      final arcRect = Rect.fromCircle(center: center, radius: ringRadius);
      final progressPaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
      canvas.drawArc(arcRect, -math.pi / 2, sweep, false, progressPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PrecisionCountdownPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.centerBgColor != centerBgColor;
  }
}

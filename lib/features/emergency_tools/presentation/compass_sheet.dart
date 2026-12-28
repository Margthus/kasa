import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/emergency_tools_service.dart';
import '../../../core/theme/kasa_theme.dart';

/// Ana sayfadaki yuvarlak pusula butonu içinde canlı dönen mini pusula ibresi.
class MiniCompassNeedle extends StatelessWidget {
  const MiniCompassNeedle({
    super.key,
    required this.heading,
    required this.accentColor,
    required this.secondaryColor,
    this.size = 28,
  });

  final double heading;
  final Color accentColor;
  final Color secondaryColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -heading * math.pi / 180.0,
      child: CustomPaint(
        size: Size.square(size),
        painter: _MiniNeedlePainter(
          northColor: accentColor,
          southColor: secondaryColor,
        ),
      ),
    );
  }
}

class _MiniNeedlePainter extends CustomPainter {
  const _MiniNeedlePainter({
    required this.northColor,
    required this.southColor,
  });

  final Color northColor;
  final Color southColor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    final northPath = Path()
      ..moveTo(c.dx, c.dy - r * 0.92)
      ..lineTo(c.dx - r * 0.28, c.dy)
      ..lineTo(c.dx + r * 0.28, c.dy)
      ..close();

    final southPath = Path()
      ..moveTo(c.dx, c.dy + r * 0.92)
      ..lineTo(c.dx - r * 0.28, c.dy)
      ..lineTo(c.dx + r * 0.28, c.dy)
      ..close();

    canvas.drawPath(northPath, Paint()..color = northColor);
    canvas.drawPath(southPath, Paint()..color = southColor.withValues(alpha: 0.45));

    canvas.drawCircle(
      c,
      r * 0.16,
      Paint()..color = northColor,
    );
    canvas.drawCircle(
      c,
      r * 0.08,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniNeedlePainter oldDelegate) {
    return oldDelegate.northColor != northColor ||
        oldDelegate.southColor != southColor;
  }
}

/// Gerçek donanım sensörlü tam ekran taktik pusula alt sayfası.
class TacticalCompassSheet extends ConsumerWidget {
  const TacticalCompassSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const TacticalCompassSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final lang = ref.watch(kasaLanguageProvider);
    final compassAsync = ref.watch(compassReadingProvider);
    final reading = compassAsync.value ?? const CompassReading.initial();

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0E1014) : colorScheme.surface;

    final accuracyInfo = switch (reading.accuracy) {
      >= 3 => (s.compassAccuracyHigh, KasaTheme.tacticalTeal),
      2 => (s.compassAccuracyMedium, const Color(0xFFE09F3E)),
      _ => (s.compassAccuracyLow, const Color(0xFFEF5350)),
    };

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(
            color: colorScheme.outline.withValues(alpha: isDark ? 0.7 : 0.25),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.explore_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                s.compassTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: accuracyInfo.$2.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: accuracyInfo.$2.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accuracyInfo.$2,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      accuracyInfo.$1,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: accuracyInfo.$2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, size: 20),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!reading.hasSensor)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.sensors_off_rounded,
                    size: 48,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.compassNoSensor,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            )
          else ...[
            // Heading readout
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${reading.roundedDegrees}°',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  reading.cardinalCode(lang),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
            Text(
              reading.cardinalFullName(lang),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 18),
            // Live rotating dial
            SizedBox(
              width: 276,
              height: 276,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Fixed top lubber triangle
                  Positioned(
                    top: 0,
                    child: CustomPaint(
                      size: const Size(18, 12),
                      painter: _LubberTrianglePainter(color: colorScheme.primary),
                    ),
                  ),
                  // Rotating compass rose
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: CustomPaint(
                      size: const Size(262, 262),
                      painter: _CompassDialPainter(
                        heading: reading.heading,
                        pitch: reading.pitch,
                        roll: reading.roll,
                        lang: lang,
                        primaryColor: colorScheme.primary,
                        tealColor: KasaTheme.tacticalTeal,
                        onSurface: colorScheme.onSurface,
                        onSurfaceVariant: colorScheme.onSurfaceVariant,
                        surfaceFill: isDark
                            ? const Color(0xFF14171E)
                            : colorScheme.surfaceContainerHighest.withValues(
                                alpha: 0.45,
                              ),
                        ringBorder: colorScheme.outline.withValues(
                          alpha: isDark ? 0.75 : 0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Pitch / Roll readout
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF14171E)
                    : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outline.withValues(alpha: isDark ? 0.6 : 0.2),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _MetricChip(
                    label: '${s.compassLevelLabel} X',
                    value: '${reading.roll.round()}°',
                  ),
                  Container(
                    width: 1,
                    height: 20,
                    color: colorScheme.outline.withValues(alpha: 0.4),
                  ),
                  _MetricChip(
                    label: '${s.compassLevelLabel} Y',
                    value: '${reading.pitch.round()}°',
                  ),
                ],
              ),
            ),
            if (reading.accuracy <= 1) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.screen_rotation_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      s.compassCalibrateHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11.5,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _LubberTrianglePainter extends CustomPainter {
  const _LubberTrianglePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LubberTrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CompassDialPainter extends CustomPainter {
  const _CompassDialPainter({
    required this.heading,
    required this.pitch,
    required this.roll,
    required this.lang,
    required this.primaryColor,
    required this.tealColor,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.surfaceFill,
    required this.ringBorder,
  });

  final double heading;
  final double pitch;
  final double roll;
  final KasaLanguage lang;
  final Color primaryColor;
  final Color tealColor;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color surfaceFill;
  final Color ringBorder;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // Outer background disc
    canvas.drawCircle(center, radius, Paint()..color = surfaceFill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = ringBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Inner subtle ring
    canvas.drawCircle(
      center,
      radius * 0.56,
      Paint()
        ..color = ringBorder.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Rotate canvas for compass dial
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-heading * math.pi / 180.0);

    // Degree tick marks
    for (int deg = 0; deg < 360; deg += 5) {
      final rad = (deg - 90) * math.pi / 180.0;
      final isCardinal = deg % 90 == 0;
      final isMajor = deg % 30 == 0;
      final tickLen = isCardinal
          ? 14.0
          : isMajor
              ? 10.0
              : 5.0;
      final strokeWidth = isCardinal
          ? 2.2
          : isMajor
              ? 1.4
              : 0.9;
      final color = deg == 0
          ? primaryColor
          : isCardinal
              ? onSurface
              : onSurfaceVariant.withValues(alpha: isMajor ? 0.7 : 0.35);

      final outer = Offset(
        math.cos(rad) * (radius - 4),
        math.sin(rad) * (radius - 4),
      );
      final inner = Offset(
        math.cos(rad) * (radius - 4 - tickLen),
        math.sin(rad) * (radius - 4 - tickLen),
      );
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = color
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }

    // Cardinal & degree labels
    final cardinals = lang == KasaLanguage.tr
        ? {0: 'K', 90: 'D', 180: 'G', 270: 'B'}
        : {0: 'N', 90: 'E', 180: 'S', 270: 'W'};

    for (final entry in cardinals.entries) {
      final deg = entry.key;
      final label = entry.value;
      final rad = (deg - 90) * math.pi / 180.0;
      final pos = Offset(
        math.cos(rad) * (radius - 32),
        math.sin(rad) * (radius - 32),
      );

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: deg == 0 ? primaryColor : onSurface,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(heading * math.pi / 180.0); // Keep letters upright
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Intercardinal degree numbers (30, 60, 120, 150, 210, 240, 300, 330)
    for (int deg = 30; deg < 360; deg += 30) {
      if (deg % 90 == 0) continue;
      final rad = (deg - 90) * math.pi / 180.0;
      final pos = Offset(
        math.cos(rad) * (radius - 29),
        math.sin(rad) * (radius - 29),
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '$deg',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: onSurfaceVariant.withValues(alpha: 0.72),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(heading * math.pi / 180.0);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // North pointer arrow inside the rose
    final northArrow = Path()
      ..moveTo(0, -(radius * 0.50))
      ..lineTo(-7, -(radius * 0.24))
      ..lineTo(7, -(radius * 0.24))
      ..close();
    canvas.drawPath(northArrow, Paint()..color = primaryColor);

    canvas.restore();

    // Fixed center crosshair
    final crossPaint = Paint()
      ..color = onSurfaceVariant.withValues(alpha: 0.32)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - 16, center.dy),
      Offset(center.dx + 16, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 16),
      Offset(center.dx, center.dy + 16),
      crossPaint,
    );

    // Live tilt bubble level in center
    final maxOffset = 22.0;
    final dx = (roll / 45.0).clamp(-1.0, 1.0) * maxOffset;
    final dy = (-pitch / 45.0).clamp(-1.0, 1.0) * maxOffset;
    final isLevel = roll.abs() < 6 && pitch.abs() < 6;
    canvas.drawCircle(
      Offset(center.dx + dx, center.dy + dy),
      6.5,
      Paint()
        ..color = (isLevel ? tealColor : primaryColor).withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = (isLevel ? tealColor : onSurfaceVariant).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _CompassDialPainter oldDelegate) {
    return oldDelegate.heading != heading ||
        oldDelegate.pitch != pitch ||
        oldDelegate.roll != roll ||
        oldDelegate.lang != lang;
  }
}

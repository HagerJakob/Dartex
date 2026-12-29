import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'darts_design_system.dart';

class GlassTile extends StatelessWidget {
  const GlassTile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    return GlassCard(
      inset: 0,
      child: Material(
        color: a.glass.withValues(alpha: 0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Metrics.radius),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 600 ? 16 : 22,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 30, color: a.secondary),
                    const Spacer(),
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 19,
                      color: a.textSecondary,
                    ),
                  ],
                ),
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * .06).clamp(
                    24.0,
                    66.0,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: a.textPrimary,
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

/// Decorative board only. No scoring or hit testing.
class TargetArt extends CustomPainter {
  TargetArt(this.a);
  final Arena a;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width * .5, size.height * .5);
    final r = size.shortestSide * .485;
    final s = r * .815;
    const step = math.pi / 10;
    const numbers = [
      20,
      1,
      18,
      4,
      13,
      6,
      10,
      15,
      2,
      17,
      3,
      19,
      7,
      16,
      8,
      11,
      14,
      9,
      12,
      5,
    ];
    final p = Paint();
    final rim = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.drawShadow(Path()..addOval(rim), BoardPalette.rim, 12, false);
    canvas.drawCircle(Offset.zero, r, p..color = BoardPalette.rim);
    for (var i = 0; i < 20; i++) {
      final theta = i * step - math.pi / 2;
      final start = theta - step / 2;
      p
        ..style = PaintingStyle.fill
        ..color = i.isEven ? a.board.singleA : a.board.singleB;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: s),
        start,
        step,
        true,
        p,
      );
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 8 / 170;
      for (final ring in [103, 166]) {
        p.color = ring == 103
            ? (i.isEven ? a.board.tripleA : a.board.tripleB)
            : (i.isEven ? a.board.doubleA : a.board.doubleB);
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: s * ring / 170),
          start,
          step,
          false,
          p,
        );
      }
      final label = TextPainter(
        text: TextSpan(
          text: numbers[i].toString(),
          style: TextStyle(
            color: const Arena().secondary,
            fontSize: r * .098,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset.fromDirection(theta, r * .90) -
            Offset(label.width / 2, label.height / 2),
      );
      label.dispose();
    }
    p
      ..color = BoardPalette.wire
      ..strokeWidth = math.max(.65, r * .004);
    for (var i = 0; i < 20; i++) {
      final theta = (i + .5) * step - math.pi / 2;
      canvas.drawLine(
        Offset.fromDirection(theta, s * .093),
        Offset.fromDirection(theta, s),
        p,
      );
    }
    p.style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset.zero,
      s * 15.9 / 170,
      p..color = a.board.singleBull,
    );
    canvas.drawCircle(Offset.zero, s * 6.35 / 170, p..color = a.board.bullseye);
    p
      ..style = PaintingStyle.stroke
      ..color = BoardPalette.wire;
    for (final mm in [6.35, 15.9, 99, 107, 162, 170]) {
      canvas.drawCircle(Offset.zero, s * mm / 170, p);
    }
    canvas.drawCircle(Offset.zero, r * .989, p);
    p
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          a.secondary.withValues(alpha: .14),
          a.background.withValues(alpha: 0),
          BoardPalette.rim.withValues(alpha: .34),
        ],
      ).createShader(rim);
    canvas.drawCircle(Offset.zero, r, p);
  }

  @override
  bool shouldRepaint(TargetArt oldDelegate) => oldDelegate.a != a;
}

class Dartboard extends StatelessWidget {
  const Dartboard({super.key, required this.arena});
  final Arena arena;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Dartscheibe',
    image: true,
    child: CustomPaint(
      painter: TargetArt(arena),
      child: const SizedBox.expand(),
    ),
  );
}

import 'package:flutter/material.dart';

import 'darts_design_system.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key, required this.tv, required this.status});
  final bool tv;
  final String status;
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < Metrics.wide && !tv;
    final fg = ink(a.background, a.textPrimary);
    final panel = Color.alphaBlend(a.glass, a.background);
    final title = Text(
      'DARTEX',
      style: TextStyle(
        fontSize: compact ? 54 : 84,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        letterSpacing: -3,
        color: fg,
      ),
    );
    final brand = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tv ? '01   /   TV DISPLAY' : '01   /   CONTROL',
          style: Metrics.label.copyWith(
            color: ink(a.background, a.textSecondary),
          ),
        ),
        FittedBox(child: title),
        Container(width: 76, height: 6, color: a.accent),
      ],
    );
    final card = GlassCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tv_rounded, color: ink(panel, a.secondary)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tv ? 'KOPPLUNGSCODE' : 'TV-VERBINDUNG',
                  style: Metrics.label.copyWith(
                    color: ink(panel, a.textPrimary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Metrics.gap),
          if (tv)
            FittedBox(
              child: Text(
                '–––  –––',
                style: TextStyle(
                  fontSize: 82,
                  fontWeight: FontWeight.w800,
                  color: ink(panel, a.textPrimary),
                ),
              ),
            ),
          Text(
            status,
            style: TextStyle(
              color: ink(panel, a.textPrimary),
              fontSize: tv ? 32 : 26,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          GlassButton(
            autofocus: tv,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('TV koppeln'),
                content: const Text(
                  'Die Kopplung ist noch nicht verfügbar. Später erscheint am Fernseher ein kurz gültiger Code, den du am iPad eingibst.',
                ),
                actions: [
                  TextButton(
                    autofocus: true,
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Schließen'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    final layout = compact
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [brand, const SizedBox(height: 48), card],
          )
        : Row(
            children: [
              Expanded(child: brand),
              const SizedBox(width: 48),
              Expanded(child: card),
            ],
          );
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(.7, -.55),
            radius: .94,
            colors: [
              Color.alphaBlend(
                a.accent.withValues(alpha: a.glow.clamp(0, 1)),
                a.background,
              ),
              a.background,
            ],
          ),
        ),
        child: CustomPaint(
          painter: Board(a),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: size.width * .07,
                  vertical: size.height * .06,
                ),
                child: tv
                    ? FittedBox(child: SizedBox(width: 1050, child: layout))
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: layout,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

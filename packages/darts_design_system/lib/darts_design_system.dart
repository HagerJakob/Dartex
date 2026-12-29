import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

enum Quality { eco, standard, high }

abstract final class Metrics {
  static const gap = 16.0,
      pad = 32.0,
      radius = 28.0,
      touch = 56.0,
      wide = 840.0,
      stroke = 1.0,
      shadow = 36.0;
  static const curve = Curves.easeOutCubic;
  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 2,
  );
}

typedef BoardColors = ({
  Color singleA,
  Color singleB,
  Color doubleA,
  Color doubleB,
  Color tripleA,
  Color tripleB,
  Color singleBull,
  Color bullseye,
});

const classicBoard = (
  singleA: BoardPalette.black,
  singleB: BoardPalette.ivory,
  doubleA: BoardPalette.red,
  doubleB: BoardPalette.green,
  tripleA: BoardPalette.red,
  tripleB: BoardPalette.green,
  singleBull: BoardPalette.green,
  bullseye: BoardPalette.red,
);
const dartexBoard = (
  singleA: Color(0xff092742),
  singleB: Color(0xfffefffa),
  doubleA: Color(0xffd23a00),
  doubleB: Color(0xff092742),
  tripleA: Color(0xffd23a00),
  tripleB: Color(0xff092742),
  singleBull: Color(0xfffefffa),
  bullseye: Color(0xffd23a00),
);

class Arena extends ThemeExtension<Arena> {
  const Arena({
    this.board = dartexBoard,
    this.primary = const Color(0xffd23a00),
    this.secondary = const Color(0xfffefffa),
    this.accent = const Color(0xffd23a00),
    this.background = const Color(0xff092742),
    this.surface = const Color(0xff123553),
    this.glassSurface = const Color(0xfffefffa),
    this.border = const Color(0x45fefffa),
    this.textPrimary = const Color(0xfffefffa),
    this.textSecondary = const Color(0xffc3d6e5),
    this.success = const Color(0xff50dfaa),
    this.warning = const Color(0xffffc567),
    this.error = const Color(0xffff7878),
    this.activePlayer = const Color(0xffd23a00),
    this.inactivePlayer = const Color(0xff92aec6),
    this.opacity = 0.09,
    this.blur = 16,
    this.glow = 0.22,
    this.motion = 1,
    this.speed = 1,
    this.brightness = Brightness.dark,
    this.quality = Quality.standard,
  });
  final BoardColors board;
  final Color primary,
      secondary,
      accent,
      background,
      surface,
      glassSurface,
      border,
      textPrimary,
      textSecondary,
      success,
      warning,
      error,
      activePlayer,
      inactivePlayer;
  final double opacity, blur, glow, motion, speed;
  final Brightness brightness;
  final Quality quality;
  @override
  Arena copyWith({
    BoardColors? board,
    Color? primary,
    Color? secondary,
    Color? accent,
    Color? background,
    Color? surface,
    Color? glassSurface,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? success,
    Color? warning,
    Color? error,
    Color? activePlayer,
    Color? inactivePlayer,
    double? opacity,
    double? blur,
    double? glow,
    double? motion,
    double? speed,
    Brightness? brightness,
    Quality? quality,
  }) => Arena(
    board: board ?? this.board,
    primary: primary ?? this.primary,
    secondary: secondary ?? this.secondary,
    accent: accent ?? this.accent,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    glassSurface: glassSurface ?? this.glassSurface,
    border: border ?? this.border,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    error: error ?? this.error,
    activePlayer: activePlayer ?? this.activePlayer,
    inactivePlayer: inactivePlayer ?? this.inactivePlayer,
    opacity: opacity ?? this.opacity,
    blur: blur ?? this.blur,
    glow: glow ?? this.glow,
    motion: motion ?? this.motion,
    speed: speed ?? this.speed,
    brightness: brightness ?? this.brightness,
    quality: quality ?? this.quality,
  );
  @override
  Arena lerp(Arena? other, double t) {
    if (other == null) return this;
    return (t < .5 ? this : other).copyWith(
      primary: Color.lerp(primary, other.primary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      glassSurface: Color.lerp(glassSurface, other.glassSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      activePlayer: Color.lerp(activePlayer, other.activePlayer, t)!,
      inactivePlayer: Color.lerp(inactivePlayer, other.inactivePlayer, t)!,
      opacity: ui.lerpDouble(opacity, other.opacity, t)!,
      blur: ui.lerpDouble(blur, other.blur, t)!,
      glow: ui.lerpDouble(glow, other.glow, t)!,
      motion: ui.lerpDouble(motion, other.motion, t)!,
      speed: ui.lerpDouble(speed, other.speed, t)!,
    );
  }

  Duration get duration => Duration(
    milliseconds: (260 * motion.clamp(0, 2) / speed.clamp(.25, 4)).round(),
  );
  Color get glass => glassSurface.withValues(alpha: opacity.clamp(0, 1));
  ThemeData theme() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: ink(primary, textPrimary),
          secondary: secondary,
          onSecondary: ink(secondary, textPrimary),
          surface: surface,
          onSurface: ink(surface, textPrimary),
          error: error,
          onError: ink(error, textPrimary),
        );
    return ThemeData(
      colorScheme: scheme,
      extensions: [this],
      scaffoldBackgroundColor: background,
    );
  }
}

Color ink(Color base, Color preferred) {
  final l = base.computeLuminance(), p = preferred.computeLuminance();
  if ((math.max(l, p) + .05) / (math.min(l, p) + .05) >= 4.5) return preferred;
  return l > .179 ? Colors.black : Colors.white;
}

extension ArenaContext on BuildContext {
  Arena get arena => Theme.of(this).extension<Arena>()!;
}

abstract final class BoardPalette {
  static const rim = Color(0xff111820),
      black = Color(0xff1a2024),
      ivory = Color(0xffe6d9bb),
      red = Color(0xffbf382e),
      green = Color(0xff127858),
      wire = Color(0xffbcc2c4);
}

class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.inset = Metrics.pad});
  final double inset;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    final r = BorderRadius.circular(Metrics.radius);
    final panel = Container(
      padding: EdgeInsets.all(inset),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            a.glassSurface.withValues(alpha: (a.opacity * 2.35).clamp(0, 1)),
            a.glass,
            a.glassSurface.withValues(alpha: a.opacity * .45),
          ],
          stops: const [0, .48, 1],
        ),
        borderRadius: r,
        border: Border.all(color: a.border, width: Metrics.stroke),
      ),
      child: child,
    );
    if (a.quality == Quality.eco || a.blur <= 0) return panel;
    final sigma = math.min(a.blur, a.quality == Quality.high ? 32.0 : 16.0);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: panel,
      ),
    );
  }
}

class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.onPressed,
    this.autofocus = false,
  });
  final VoidCallback onPressed;
  final bool autofocus;
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    return FilledButton.icon(
      autofocus: autofocus,
      onPressed: onPressed,
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(0, Metrics.touch),
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : a.duration,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                width: 3,
                color: states.contains(WidgetState.focused)
                    ? ink(a.primary, a.secondary)
                    : a.primary,
              ),
            ),
          ),
      icon: const Icon(Icons.cast),
      label: const Text('Kopplung erklären'),
    );
  }
}

/// Decorative board behind the device-specific content.
class Board extends CustomPainter {
  Board(this.a);
  final Arena a;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .82, size.height * .43);
    final radius = size.shortestSide * .54;
    final pen = Paint()..style = PaintingStyle.stroke;
    for (final scale in [.13, .5, .56, .87, .94, 1.18]) {
      pen
        ..color = a.border.withValues(alpha: .13)
        ..strokeWidth = 1;
      canvas.drawCircle(center, radius * scale, pen);
    }
    for (var i = 0; i < 60; i++) {
      final angle = i * math.pi / 30;
      pen
        ..strokeWidth = i % 3 == 0 ? 3 : 1
        ..color = i >= 45 && i < 54 ? a.accent : a.border;
      canvas.drawLine(
        center + Offset.fromDirection(angle, radius * .98),
        center + Offset.fromDirection(angle, radius * (i % 3 == 0 ? 1.04 : 1)),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(Board oldDelegate) => oldDelegate.a != a;
}

void launch(Widget app) {
  WidgetsFlutterBinding.ensureInitialized();
  ui.PlatformDispatcher.instance.onError = (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    return true;
  };
  runApp(app);
}

extension EditableBoard on BoardColors {
  BoardColors recolor({
    Color? singleA,
    Color? singleB,
    Color? doubleA,
    Color? doubleB,
    Color? tripleA,
    Color? tripleB,
    Color? singleBull,
    Color? bullseye,
  }) => (
    singleA: singleA ?? this.singleA,
    singleB: singleB ?? this.singleB,
    doubleA: doubleA ?? this.doubleA,
    doubleB: doubleB ?? this.doubleB,
    tripleA: tripleA ?? this.tripleA,
    tripleB: tripleB ?? this.tripleB,
    singleBull: singleBull ?? this.singleBull,
    bullseye: bullseye ?? this.bullseye,
  );
}

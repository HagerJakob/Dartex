import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_design_system/menu.dart';
import 'package:darts_design_system/personalization.dart';

import 'preferences.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<SettingsPage> {
  late Arena draft = ref.read(themeProvider);
  Color darkBackground = original.background;
  Color lightBackground = paper;
  bool busy = false;
  bool failed = false;
  void update(Arena value) => setState(() {
    if (draft.background.computeLuminance() > .179) {
      lightBackground = draft.background;
    } else {
      darkBackground = draft.background;
    }
    draft = value;
    failed = false;
  });
  Future<void> save() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await ref.read(themeProvider.notifier).save(draft);
      if (mounted) {
        context.go('/');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          failed = true;
        });
      }
    }
  }

  Future<void> pick(
    String name,
    Color current,
    Arena Function(Color) apply,
  ) async {
    final color = await showDialog<Color>(
      context: context,
      builder: (_) =>
          Theme(data: draft.resolve().theme(), child: _Picker(name, current)),
    );
    if (mounted && color != null) {
      update(apply(color));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = draft.resolve();
    final light = a.brightness == Brightness.light;
    final theme = a.theme();
    final foreground = a.textPrimary;
    return Theme(
      data: theme.copyWith(
        sliderTheme: SliderThemeData(
          activeTrackColor: foreground,
          thumbColor: foreground,
          inactiveTrackColor: a.border,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: foreground,
            minimumSize: const Size(0, Metrics.touch),
          ),
        ),
      ),
      child: PopScope(
        canPop: !busy,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final wide = box.maxWidth >= 880 && box.maxHeight > 480;
                final compact = box.maxWidth < 600;
                final preview = _Preview(a);
                Widget colors(
                  String name,
                  Color c,
                  Arena Function(Color) apply,
                ) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(name),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 12),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c,
                          border: Border.all(color: a.border, width: 2),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                  onTap: () => pick(name, c, apply),
                );
                Widget slider(
                  String name,
                  double value,
                  double low,
                  double high,
                  int steps,
                  String display,
                  Arena Function(double) apply,
                ) => Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(name)),
                        Text(
                          display,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Slider(
                      value: value,
                      min: low,
                      max: high,
                      divisions: steps,
                      label: display,
                      onChanged: (v) => update(apply(v)),
                    ),
                  ],
                );
                Widget panel(String name, List<Widget> children) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: GlassCard(
                    inset: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(name, style: Metrics.label),
                        const SizedBox(height: 14),
                        ...children,
                      ],
                    ),
                  ),
                );
                final controls = ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    if (!wide && box.maxHeight < 560)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: preview,
                      ),
                    panel('VORLAGEN', [
                      Wrap(
                        spacing: 8,
                        runSpacing: 10,
                        children: [
                          for (final entry in presets.entries)
                            Semantics(
                              selected: entry.value.encode() == draft.encode(),
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: foreground,
                                  minimumSize: const Size(0, 50),
                                  side: BorderSide(
                                    color:
                                        entry.value.encode() == draft.encode()
                                        ? foreground
                                        : a.border,
                                  ),
                                ),
                                icon: CircleAvatar(
                                  radius: 9,
                                  backgroundColor: entry.value.primary,
                                ),
                                onPressed: () => update(entry.value),
                                label: Text(entry.key),
                              ),
                            ),
                        ],
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Helles Design'),
                        value: light,
                        onChanged: (v) => update(
                          draft.copyWith(
                            background: v ? lightBackground : darkBackground,
                          ),
                        ),
                      ),
                    ]),
                    panel('FARBEN', [
                      colors(
                        'Hauptfarbe',
                        a.primary,
                        (v) => draft.copyWith(primary: v),
                      ),
                      colors(
                        'Akzentfarbe',
                        a.accent,
                        (v) => draft.copyWith(accent: v),
                      ),
                      colors(
                        'Hintergrund',
                        a.background,
                        (v) => draft.copyWith(background: v),
                      ),
                      colors(
                        'Aktiver Spieler',
                        a.activePlayer,
                        (v) => draft.copyWith(activePlayer: v),
                      ),
                      const Text(
                        'Die Schrift passt sich der Hintergrundfarbe an.',
                      ),
                    ]),
                    panel('GLAS & LICHT', [
                      slider(
                        'Glasdeckkraft',
                        a.opacity,
                        0,
                        .22,
                        22,
                        '${(a.opacity * 100).round()} %',
                        (v) => draft.copyWith(opacity: v),
                      ),
                      slider(
                        'Unschärfe',
                        a.blur,
                        0,
                        32,
                        32,
                        '${a.blur.round()} px',
                        (v) => draft.copyWith(blur: v),
                      ),
                      slider(
                        'Leuchten',
                        a.glow,
                        0,
                        .5,
                        50,
                        '${(a.glow * 100).round()} %',
                        (v) => draft.copyWith(glow: v),
                      ),
                    ]),
                    panel('BEWEGUNG', [
                      slider(
                        'Intensität',
                        a.motion,
                        0,
                        2,
                        20,
                        '${(a.motion * 100).round()} %',
                        (v) => draft.copyWith(motion: v),
                      ),
                      slider(
                        'Tempo',
                        a.speed,
                        .5,
                        2,
                        15,
                        '${a.speed.toStringAsFixed(1)} ×',
                        (v) => draft.copyWith(speed: v),
                      ),
                      if (MediaQuery.disableAnimationsOf(context))
                        const Text('Bewegung ist auf diesem Gerät reduziert.'),
                    ]),
                  ],
                );
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 12 : 28,
                    vertical: 8,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Hauptmenü',
                            onPressed: busy ? null : () => context.go('/'),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          Expanded(
                            child: Text(
                              'Design',
                              style: TextStyle(
                                fontSize: compact ? 24 : 32,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: busy ? null : () => update(original),
                            icon: const Icon(Icons.restart_alt),
                            label: const Text('Zurücksetzen'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: AbsorbPointer(
                          absorbing: busy,
                          child: wide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: preview),
                                    const SizedBox(width: 24),
                                    Expanded(child: controls),
                                  ],
                                )
                              : Column(
                                  children: [
                                    if (box.maxHeight >= 560) ...[
                                      preview,
                                      const SizedBox(height: 12),
                                    ],
                                    Expanded(child: controls),
                                  ],
                                ),
                        ),
                      ),
                      if (failed)
                        const Text(
                          'Speichern fehlgeschlagen. Prüfe den lokalen Browserspeicher.',
                        ),
                      Row(
                        children: [
                          TextButton(
                            onPressed: busy ? null : () => context.go('/'),
                            child: const Text('Verwerfen'),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: busy ? null : save,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(120, 50),
                            ),
                            child: Text(busy ? 'Speichere …' : 'Speichern'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatefulWidget {
  const _Preview(this.a);
  final Arena a;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  bool moved = false;
  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : a.duration;
    return LayoutBuilder(
      builder: (context, box) {
        final height = (box.maxWidth * .55).clamp(
          158.0,
          MediaQuery.sizeOf(context).height * .42 < 158
              ? 158.0
              : MediaQuery.sizeOf(context).height * .42,
        );
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Metrics.radius),
                    gradient: RadialGradient(
                      center: const Alignment(.55, 0),
                      colors: [
                        a.accent.withValues(alpha: a.glow),
                        a.background,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: height * .14,
                top: height * .1,
                child: AnimatedRotation(
                  turns: moved ? a.motion * .05 : 0,
                  duration: duration,
                  curve: Metrics.curve,
                  child: CustomPaint(
                    size: Size.square(height * .8),
                    painter: TargetArt(a),
                  ),
                ),
              ),
              Positioned.fill(
                right: box.maxWidth * .38,
                child: GlassCard(
                  inset: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FittedBox(
                        child: Row(
                          children: [
                            Icon(Icons.circle, color: a.activePlayer, size: 13),
                            const SizedBox(width: 8),
                            const Text('VORSCHAU', style: Metrics.label),
                          ],
                        ),
                      ),
                      FittedBox(
                        child: Text(
                          'Game on.',
                          style: TextStyle(
                            fontSize: height * .18,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: () => setState(() => moved = !moved),
                        child: const Text('Testen'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Picker extends StatefulWidget {
  const _Picker(this.name, this.color);
  final String name;
  final Color color;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late HSVColor hsv = HSVColor.fromColor(widget.color);

  void select(Offset point, double diameter) {
    final radius = diameter / 2;
    final vector = point - Offset(radius, radius);
    setState(
      () => hsv = hsv
          .withHue(vector.direction * 180 / math.pi % 360)
          .withSaturation((vector.distance / radius).clamp(0, 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    final color = hsv.toColor();
    final screen = MediaQuery.sizeOf(context);
    final diameter = math
        .min(screen.width - 116, screen.height - 295)
        .clamp(156.0, 320.0);
    return Dialog(
      backgroundColor: a.surface.withValues(alpha: .88),
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 416),
        child: GlassCard(
          inset: 20,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.name,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: a.textPrimary,
                        ),
                      ),
                    ),
                    for (final sample in [widget.color, color]) ...[
                      if (identical(sample, color))
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(Icons.arrow_forward_rounded, size: 16),
                        ),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: sample,
                          border: Border.all(color: a.border, width: 2),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                Semantics(
                  label: 'Farbkreis für Farbton und Sättigung',
                  value:
                      '${hsv.hue.round()} Grad, ${(hsv.saturation * 100).round()} Prozent',
                  child: GestureDetector(
                    key: const ValueKey('color-wheel'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (e) => select(e.localPosition, diameter),
                    onPanStart: (e) => select(e.localPosition, diameter),
                    onPanUpdate: (e) => select(e.localPosition, diameter),
                    child: CustomPaint(
                      size: Size.square(diameter),
                      painter: _WheelPainter(hsv),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    const Expanded(child: Text('Helligkeit')),
                    Text('${(hsv.value * 100).round()} %'),
                  ],
                ),
                Slider(
                  activeColor: a.textPrimary,
                  inactiveColor: a.border,
                  value: hsv.value,
                  onChanged: (value) =>
                      setState(() => hsv = hsv.withValue(value)),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: a.textPrimary,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Abbrechen'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, color),
                      child: const Text('Übernehmen'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter(this.hsv);
  final HSVColor hsv;
  static final spectrum = SweepGradient(
    colors: [
      for (var i = 0; i <= 6; i++)
        HSVColor.fromAHSV(1, i * 60.0, 1, 1).toColor(),
    ],
  );
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final center = bounds.center;
    final radius = size.shortestSide / 2;
    final paint = Paint()..shader = spectrum.createShader(bounds);
    canvas.drawCircle(center, radius, paint);
    paint.shader = const RadialGradient(
      colors: [Colors.white, Color(0x00ffffff)],
    ).createShader(bounds);
    canvas.drawCircle(center, radius, paint);
    paint
      ..shader = null
      ..color = Colors.black.withValues(alpha: 1 - hsv.value);
    canvas.drawCircle(center, radius, paint);
    final pos =
        center +
        Offset.fromDirection(hsv.hue * math.pi / 180, hsv.saturation * radius);
    canvas.drawShadow(
      Path()..addOval(Rect.fromCircle(center: pos, radius: 14)),
      Colors.black,
      5,
      false,
    );
    canvas.drawCircle(pos, 14, paint..color = Colors.black54);
    canvas.drawCircle(pos, 13, paint..color = Colors.white);
    canvas.drawCircle(pos, 10, paint..color = hsv.toColor());
  }

  @override
  bool shouldRepaint(_WheelPainter oldDelegate) => oldDelegate.hsv != hsv;
}

import 'dart:convert';

import 'package:flutter/material.dart';

import 'darts_design_system.dart';

const original = Arena();
const paper = Color(0xffe6eef7);
const presets = {
  'Dartex Original': original,
  'Polarlicht': Arena(
    primary: Color(0xff007364),
    accent: Color(0xff34ebbd),
    background: Color(0xff032e33),
  ),
  'Neon': Arena(
    primary: Color(0xff8437ce),
    accent: Color(0xffff6fa3),
    background: Color(0xff211139),
  ),
  'Tageslicht': Arena(
    primary: Color(0xff1657ae),
    accent: Color(0xffea631a),
    background: paper,
  ),
};
String hexColor(Color c) =>
    c.toARGB32().toRadixString(16).substring(2).toUpperCase();

/// Store only user choices. Recompute contrast and surfaces on every load.
extension Appearance on Arena {
  Arena resolve() {
    final light = background.computeLuminance() > .179;
    final fg = ink(
      background,
      light ? original.background : original.textPrimary,
    );
    final same = background == original.background;
    final base = light ? original.secondary : original.background;
    // Keep dark midtones readable as the user increases glass opacity.
    final darkGlass = Color.lerp(background, original.secondary, .72)!;
    final tint = light
        ? original.secondary
        : same
        ? original.glassSurface
        : darkGlass;
    final strongest = Color.alphaBlend(
      tint.withValues(alpha: opacity * 2.35),
      background,
    );
    final protect = !light && strongest.computeLuminance() > .179;
    return copyWith(
      brightness: light ? Brightness.light : Brightness.dark,
      surface: same ? original.surface : Color.lerp(background, base, .17),
      glassSurface: protect ? original.background : tint,
      secondary: fg,
      textPrimary: fg,
      textSecondary: same
          ? original.textSecondary
          : ink(background, Color.lerp(fg, background, .16)!),
      border: fg.withValues(alpha: light ? .24 : .27),
      inactivePlayer: protect
          ? original.background
          : same
          ? original.inactivePlayer
          : Color.lerp(background, fg, .33),
      quality: blur > 16 ? Quality.high : Quality.standard,
    );
  }

  String encode() => jsonEncode({
    'version': 1,
    'primary': hexColor(primary),
    'accent': hexColor(accent),
    'background': hexColor(background),
    'activePlayer': hexColor(activePlayer),
    'opacity': opacity,
    'blur': blur,
    'glow': glow,
    'motion': motion,
    'speed': speed,
  });
}

Arena decodeAppearance(String? value) {
  if (value == null) return original;
  final data = jsonDecode(value);
  if (data is! Map<String, dynamic> || data['version'] != 1) {
    throw const FormatException('Designversion');
  }
  Color color(String key) {
    final v = data[key];
    if (v is! String || !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(v)) {
      throw FormatException(key);
    }
    return Color(int.parse('ff$v', radix: 16));
  }

  double number(String key, double low, double high) {
    final v = data[key];
    if (v is! num || !v.isFinite || v < low || v > high) {
      throw FormatException(key);
    }
    return v.toDouble();
  }

  return Arena(
    primary: color('primary'),
    accent: color('accent'),
    background: color('background'),
    activePlayer: color('activePlayer'),
    opacity: number('opacity', 0, .22),
    blur: number('blur', 0, 32),
    glow: number('glow', 0, .5),
    motion: number('motion', 0, 2),
    speed: number('speed', .5, 2),
  );
}

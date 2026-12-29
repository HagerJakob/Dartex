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
    activePlayer: Color(0xff007364),
    board: (
      singleA: Color(0xff092a30),
      singleB: Color(0xffdbfff0),
      doubleA: Color(0xff00a688),
      doubleB: Color(0xff55eacb),
      tripleA: Color(0xff00a688),
      tripleB: Color(0xff55eacb),
      singleBull: Color(0xff55eacb),
      bullseye: Color(0xff00a688),
    ),
  ),
  'Neon': Arena(
    primary: Color(0xff8437ce),
    accent: Color(0xffff6fa3),
    background: Color(0xff211139),
    activePlayer: Color(0xff8437ce),
    board: (
      singleA: Color(0xff231037),
      singleB: Color(0xfff4ddff),
      doubleA: Color(0xffed398d),
      doubleB: Color(0xff9951ff),
      tripleA: Color(0xffed398d),
      tripleB: Color(0xff9951ff),
      singleBull: Color(0xff9951ff),
      bullseye: Color(0xffed398d),
    ),
  ),
  'Tageslicht': Arena(
    primary: Color(0xff1657ae),
    accent: Color(0xffea631a),
    background: Color(0xffe6eef7),
    activePlayer: Color(0xff1657ae),
    board: (
      singleA: Color(0xff132f53),
      singleB: Color(0xfffff7df),
      doubleA: Color(0xff1664c7),
      doubleB: Color(0xffff792c),
      tripleA: Color(0xff1664c7),
      tripleB: Color(0xffff792c),
      singleBull: Color(0xffff792c),
      bullseye: Color(0xff1664c7),
    ),
  ),
  'Mitternacht': Arena(
    primary: Color(0xff305bdb),
    accent: Color(0xff57d6ff),
    background: Color(0xff080e23),
    activePlayer: Color(0xff305bdb),
    board: (
      singleA: Color(0xff0b1633),
      singleB: Color(0xffcdeaff),
      doubleA: Color(0xff4169f1),
      doubleB: Color(0xff36c9ed),
      tripleA: Color(0xff4169f1),
      tripleB: Color(0xff36c9ed),
      singleBull: Color(0xff36c9ed),
      bullseye: Color(0xff4169f1),
    ),
  ),
  'Goldrausch': Arena(
    primary: Color(0xffa76b12),
    accent: Color(0xffffd170),
    background: Color(0xff201911),
    activePlayer: Color(0xffa76b12),
    board: (
      singleA: Color(0xff231a12),
      singleB: Color(0xfffff0cd),
      doubleA: Color(0xffc88a26),
      doubleB: Color(0xfffadc78),
      tripleA: Color(0xffc88a26),
      tripleB: Color(0xfffadc78),
      singleBull: Color(0xfffadc78),
      bullseye: Color(0xffc88a26),
    ),
  ),
  'Glut': Arena(
    primary: Color(0xffc22d21),
    accent: Color(0xffff8e40),
    background: Color(0xff290e10),
    activePlayer: Color(0xffc22d21),
    board: (
      singleA: Color(0xff260e13),
      singleB: Color(0xffffe4c8),
      doubleA: Color(0xffe23528),
      doubleB: Color(0xffff9235),
      tripleA: Color(0xffe23528),
      tripleB: Color(0xffff9235),
      singleBull: Color(0xffff9235),
      bullseye: Color(0xffe23528),
    ),
  ),
  'Wald': Arena(
    primary: Color(0xff287354),
    accent: Color(0xffa8d842),
    background: Color(0xff09241c),
    activePlayer: Color(0xff287354),
    board: (
      singleA: Color(0xff122d23),
      singleB: Color(0xffe8f2cd),
      doubleA: Color(0xff389661),
      doubleB: Color(0xffb6df53),
      tripleA: Color(0xff389661),
      tripleB: Color(0xffb6df53),
      singleBull: Color(0xffb6df53),
      bullseye: Color(0xff389661),
    ),
  ),
  'Eis': Arena(
    primary: Color(0xff006d88),
    accent: Color(0xff19adc7),
    background: Color(0xffe0f5f8),
    activePlayer: Color(0xff006d88),
    board: (
      singleA: Color(0xff093e56),
      singleB: Color(0xfff5ffff),
      doubleA: Color(0xff00759f),
      doubleB: Color(0xff41d4db),
      tripleA: Color(0xff00759f),
      tripleB: Color(0xff41d4db),
      singleBull: Color(0xff41d4db),
      bullseye: Color(0xff00759f),
    ),
  ),
  'Kirschblüte': Arena(
    primary: Color(0xffb52a62),
    accent: Color(0xffe75988),
    background: Color(0xffffeaf0),
    activePlayer: Color(0xffb52a62),
    board: (
      singleA: Color(0xff40162e),
      singleB: Color(0xfffff4fa),
      doubleA: Color(0xffc82e69),
      doubleB: Color(0xffff8fae),
      tripleA: Color(0xffc82e69),
      tripleB: Color(0xffff8fae),
      singleBull: Color(0xffff8fae),
      bullseye: Color(0xffc82e69),
    ),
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
    'version': 3,
    'singleBull': hexColor(board.singleBull),
    'bullseye': hexColor(board.bullseye),
    'singleA': hexColor(board.singleA),
    'singleB': hexColor(board.singleB),
    'doubleA': hexColor(board.doubleA),
    'doubleB': hexColor(board.doubleB),
    'tripleA': hexColor(board.tripleA),
    'tripleB': hexColor(board.tripleB),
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
  if (data is! Map<String, dynamic> ||
      (data['version'] != 1 && data['version'] != 2 && data['version'] != 3)) {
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
    board: data['version'] == 1
        ? classicBoard
        : (
            singleA: color('singleA'),
            singleB: color('singleB'),
            doubleA: color('doubleA'),
            doubleB: color('doubleB'),
            tripleA: color('tripleA'),
            tripleB: color('tripleB'),
            singleBull: color(data['version'] == 3 ? 'singleBull' : 'doubleB'),
            bullseye: color(data['version'] == 3 ? 'bullseye' : 'doubleA'),
          ),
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

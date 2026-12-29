import 'dart:math' as math;
import 'dart:async';

import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_design_system/menu.dart';
import 'package:darts_design_system/personalization.dart';
import 'package:darts_models/darts_models.dart';
import 'package:darts_sync/darts_sync.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Snapshot;

import 'cloud_auth.dart';
import 'display_state.dart';
import 'supabase_display_transport.dart';

final displayTransportProvider = Provider<SupabaseDisplayTransport?>((ref) {
  if (!ref.watch(cloudConfiguredProvider)) return null;
  final transport = SupabaseDisplayTransport(Supabase.instance.client);
  ref.onDispose(() => unawaited(transport.close()));
  return transport;
});

final displayPairingProvider = StreamProvider<Pairing?>((ref) async* {
  if (!await ref.watch(cloudSessionProvider.future)) return;
  final transport = ref.watch(displayTransportProvider);
  if (transport == null) return;
  yield* transport.codes;
});
final displayPairingEventsProvider = Provider<Stream<Pairing>>((ref) async* {
  if (!await ref.watch(cloudSessionProvider.future)) return;
  final transport = ref.watch(displayTransportProvider);
  if (transport == null) return;
  yield* transport.codes;
});

final displaySnapshotProvider = StreamProvider<Snapshot?>((ref) async* {
  final transport = ref.watch(displayTransportProvider);
  if (transport == null) return;
  await for (final pairing in ref.watch(displayPairingEventsProvider)) {
    await for (final snapshot in transport.watch(pairing.sessionId)) {
      if (snapshot != null) yield snapshot;
      if (snapshot == null) break;
    }
  }
});

final currentDisplayPairingProvider = Provider<Pairing?>(
  (ref) => ref.watch(displayPairingProvider).asData?.value,
);

final displayLinkProvider = Provider<LinkStatus>((ref) {
  final transport = ref.watch(displayTransportProvider);
  final pairing = ref.watch(displayPairingProvider);
  if (transport == null || pairing.hasError) return LinkStatus.disconnected;
  final status = ref.watch(displayStatusProvider);
  if (status.asData?.value == LinkStatus.connected) return LinkStatus.connected;
  return status.asData?.value ?? LinkStatus.paired;
});

final displayStatusProvider = StreamProvider<LinkStatus>((ref) {
  final transport = ref.watch(displayTransportProvider);
  return transport?.status ?? const Stream<LinkStatus>.empty();
});

class TvDisplayPage extends ConsumerWidget {
  const TvDisplayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arena = ref.watch(tvArenaProvider);
    final link = ref.watch(displayLinkProvider);
    final pairing = ref.watch(currentDisplayPairingProvider);
    final configured = ref.watch(cloudConfiguredProvider);
    final session = ref.watch(cloudSessionProvider);
    final codeError = ref.watch(displayTransportProvider)?.pairingError;
    final pairingPanel = _PairingPanel(
      arena: arena,
      pairing: pairing,
      compact: !(MediaQuery.sizeOf(context).width < 720),
      message: !configured
          ? 'TV-Verbindung ist nicht eingerichtet.'
          : session.isLoading
          ? 'Fernseher wird angemeldet …'
          : session.asData?.value != true
          ? 'TV-Anmeldung fehlgeschlagen.'
          : 'Kopplungscode wird angefordert …',
      codeError: codeError,
    );
    final snapshotValue = ref.watch(displaySnapshotProvider);
    final snapshot = snapshotValue.asData?.value;
    final state = snapshot == null ? null : DisplayState.tryParse(snapshot);
    final size = MediaQuery.sizeOf(context);
    final horizontal = size.width < 720;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(.58, -.35),
            radius: 1.2,
            colors: [
              Color.alphaBlend(
                arena.accent.withValues(alpha: .18),
                arena.surface,
              ),
              arena.background,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: (size.width * .035).clamp(20, 72),
              vertical: (size.height * .035).clamp(14, 48),
            ),
            child: state?.match != null
                ? _MatchDisplay(arena: arena, state: state!, link: link)
                : horizontal
                ? Column(
                    children: [
                      _Header(arena: arena, link: link),
                      const SizedBox(height: 8),
                      Expanded(
                        child: _BoardStage(arena: arena, state: state),
                      ),
                      if (link != LinkStatus.connected && size.height > 680)
                        pairingPanel,
                      _HitPanel(arena: arena, state: state),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: _DisplayInfo(
                          arena: arena,
                          link: link,
                          state: state,
                          pairingPanel: pairingPanel,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 6,
                        child: _BoardStage(arena: arena, state: state),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

Arena decodeTvAppearance(String encoded) =>
    decodeAppearance(encoded).resolve().copyWith(quality: Quality.eco);

final tvAppearanceProvider = StreamProvider<Arena>((ref) async* {
  final transport = ref.watch(displayTransportProvider);
  if (transport == null) return;
  await for (final encoded in transport.appearances) {
    try {
      yield decodeTvAppearance(encoded);
    } on FormatException {
      // Keep the last valid theme.
    }
  }
});

final tvArenaProvider = Provider(
  (ref) =>
      ref.watch(tvAppearanceProvider).asData?.value ??
      const Arena(quality: Quality.eco),
);

class _MatchDisplay extends StatelessWidget {
  const _MatchDisplay({
    required this.arena,
    required this.state,
    required this.link,
  });

  final Arena arena;
  final DisplayState state;
  final LinkStatus link;

  @override
  Widget build(BuildContext context) {
    final match = state.match!;
    final narrow = MediaQuery.sizeOf(context).width < 720;
    final compact = MediaQuery.sizeOf(context).height < 600;
    final active = match.players[match.active];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('DARTEX  /  ${state.mode}', style: Metrics.label),
            const Spacer(),
            _LinkBadge(arena: arena, link: link),
          ],
        ),
        const SizedBox(height: 10),
        if (!narrow)
          Row(
            children: [
              for (final (i, player) in match.players.indexed)
                Expanded(
                  flex: i == match.active ? 3 : 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _PlayerScore(
                      arena: arena,
                      player: player,
                      active: i == match.active,
                      compact: compact,
                    ),
                  ),
                ),
            ],
          )
        else
          _PlayerScore(
            arena: arena,
            player: active,
            active: true,
            compact: true,
          ),
        const SizedBox(height: 10),
        Expanded(
          child: Flex(
            direction: narrow ? Axis.vertical : Axis.horizontal,
            children: [
              Expanded(
                flex: 3,
                child: _BoardStage(arena: arena, state: state),
              ),
              Expanded(
                flex: narrow ? 2 : 1,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(8),
                    child: GlassCard(
                      inset: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${active.name} am Wurf',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text('Aktuelle Aufnahme', style: Metrics.label),
                          Text(
                            [
                              ...match.turn,
                              for (var i = match.turn.length; i < 3; i++) '—',
                            ].join('   '),
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          if (match.boardPlayer case final boardPlayer?) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Auf der Scheibe · ${match.players[boardPlayer].name}',
                              style: Metrics.label,
                            ),
                            Text(
                              match.board.map((dart) => dart.label).join('   '),
                            ),
                          ],
                          if (state.mode != 'Cricket') ...[
                            const SizedBox(height: 12),
                            Text('FINISH', style: Metrics.label),
                            Text(
                              match.finish.isEmpty
                                  ? 'Kein Finish möglich'
                                  : match.finish.join('  →  '),
                              style: TextStyle(
                                color: arena.success,
                                fontSize: compact ? 19 : 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlayerScore extends StatelessWidget {
  const _PlayerScore({
    required this.arena,
    required this.player,
    required this.active,
    required this.compact,
  });
  final Arena arena;
  final DisplayPlayer player;
  final bool active;
  final bool compact;

  @override
  Widget build(BuildContext context) => GlassCard(
    inset: compact ? 8 : 14,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          player.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active
                ? ink(arena.glassSurface, arena.activePlayer)
                : arena.textPrimary,
            fontSize: compact ? 16 : 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          '${player.points}',
          style: TextStyle(
            fontSize: compact ? (active ? 42 : 30) : (active ? 74 : 52),
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        Text(
          'Ø ${player.average.toStringAsFixed(1)}  ·  Legs ${player.legs}  ·  Sätze ${player.sets}',
        ),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.arena, required this.link});
  final Arena arena;
  final LinkStatus link;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        'DARTEX',
        style: TextStyle(
          color: arena.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: -1,
        ),
      ),
      const Spacer(),
      _LinkBadge(arena: arena, link: link),
    ],
  );
}

class _DisplayInfo extends StatelessWidget {
  const _DisplayInfo({
    required this.arena,
    required this.link,
    this.state,
    required this.pairingPanel,
  });
  final Arena arena;
  final LinkStatus link;
  final DisplayState? state;
  final Widget pairingPanel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        '02   /   TV DISPLAY',
        style: Metrics.label.copyWith(color: arena.textSecondary),
      ),
      const SizedBox(height: 8),
      Text(
        'DARTEX',
        style: TextStyle(
          color: arena.textPrimary,
          fontSize: 44,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: -2,
        ),
      ),
      Container(width: 66, height: 5, color: arena.accent),
      const SizedBox(height: 14),
      _LinkBadge(arena: arena, link: link),
      if (link != LinkStatus.connected) ...[
        const SizedBox(height: 10),
        pairingPanel,
      ],
      const SizedBox(height: 12),
      _HitPanel(arena: arena, state: state),
      const SizedBox(height: 10),
      Text(
        'SPIELSTEUERUNG AM IPAD',
        style: Metrics.label.copyWith(
          color: arena.textSecondary,
          fontSize: 11,
          letterSpacing: 1.5,
        ),
      ),
    ],
  );
}

class _PairingPanel extends StatelessWidget {
  const _PairingPanel({
    required this.arena,
    required this.pairing,
    required this.message,
    required this.codeError,
    this.compact = false,
  });
  final Arena arena;
  final Pairing? pairing;
  final String message;
  final ValueNotifier<String?>? codeError;
  final bool compact;

  @override
  Widget build(BuildContext context) => GlassCard(
    inset: compact ? 12 : 18,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'KOPPLUNGSCODE',
          style: Metrics.label.copyWith(color: arena.textSecondary),
        ),
        SizedBox(height: compact ? 2 : 8),
        Text(
          pairing?.code ?? '--------',
          style: TextStyle(
            color: arena.textPrimary,
            fontSize: compact ? 20 : 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 4,
          ),
        ),
        SizedBox(height: compact ? 0 : 4),
        if (codeError case final error?)
          ValueListenableBuilder<String?>(
            valueListenable: error,
            builder: (context, failure, child) => _hint(failure),
          )
        else
          _hint(null),
      ],
    ),
  );

  Widget _hint(String? failure) => Text(
    failure ?? (pairing == null ? message : 'Am iPad unter TV eingeben'),
    style: TextStyle(color: arena.textSecondary, fontSize: 12),
  );
}

class _LinkBadge extends StatelessWidget {
  const _LinkBadge({required this.arena, required this.link});
  final Arena arena;
  final LinkStatus link;

  @override
  Widget build(BuildContext context) {
    final connected = link == LinkStatus.connected;
    final reconnecting = link == LinkStatus.reconnecting;
    final paired = link == LinkStatus.paired;
    final color = connected ? arena.success : arena.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          connected
              ? Icons.cast_connected_rounded
              : reconnecting
              ? Icons.sync_rounded
              : paired
              ? Icons.pin_outlined
              : Icons.tv_off_rounded,
          size: 20,
          color: color,
        ),
        const SizedBox(width: 8),
        Text(
          connected
              ? 'VERBUNDEN'
              : reconnecting
              ? 'VERBINDET â€¦'
              : paired
              ? 'KOPPLUNG AKTIV'
              : 'NICHT VERBUNDEN',
          style: Metrics.label.copyWith(color: color, fontSize: 11),
        ),
      ],
    );
  }
}

class _HitPanel extends StatelessWidget {
  const _HitPanel({required this.arena, this.state});
  final Arena arena;
  final DisplayState? state;

  @override
  Widget build(BuildContext context) {
    final hit = state?.lastHit;
    return GlassCard(
      inset: 20,
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        switchInCurve: Metrics.curve,
        child: Column(
          key: ValueKey('${state?.sessionId}:${state?.revision}:${hit?.label}'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              state?.mode.toUpperCase() ?? 'BEREIT FÃœR DEIN SPIEL',
              style: Metrics.label.copyWith(color: arena.textSecondary),
            ),
            const SizedBox(height: 10),
            Text(
              hit?.label ??
                  (state == null ? 'WARTET AUF DAS IPAD' : 'NOCH KEIN WURF'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: hit == null ? arena.textPrimary : arena.warning,
                fontSize: hit == null ? 25 : 36,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hit == null
                  ? 'Die Dartscheibe wird hier live visualisiert.'
                  : 'DART ${state?.dartCount}  Â·  REV ${state?.revision}',
              style: TextStyle(color: arena.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardStage extends StatelessWidget {
  const _BoardStage({required this.arena, this.state});
  final Arena arena;
  final DisplayState? state;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = math.min(constraints.maxWidth, constraints.maxHeight);
      final hit = state?.lastHit;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      return Center(
        child: SizedBox.square(
          dimension: side,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Dartboard(arena: arena),
              if (state?.match case final match?)
                TweenAnimationBuilder<double>(
                  key: ValueKey((state?.sessionId, state?.revision)),
                  tween: Tween(begin: 0, end: 1),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, child) => CustomPaint(
                    painter: _DartMarkers(arena, match.board, progress),
                  ),
                ),
              if (hit != null)
                TweenAnimationBuilder<double>(
                  key: ValueKey(
                    '${state?.sessionId}:${state?.revision}:${hit.field}:${hit.factor}',
                  ),
                  tween: Tween(begin: .15, end: 1),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 720),
                  curve: Curves.easeOutCubic,
                  builder: (context, opacity, child) => CustomPaint(
                    painter: HitHighlightPainter(
                      arena: arena,
                      hit: hit,
                      opacity: opacity,
                    ),
                    child: child,
                  ),
                  child: const SizedBox.expand(),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _DartMarkers extends CustomPainter {
  const _DartMarkers(this.arena, this.hits, this.progress);
  final Arena arena;
  final List<DisplayHit> hits;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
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
    final unit = size.shortestSide;
    final center = size.center(Offset.zero);
    final playable = unit * .485 * .815;
    for (final (index, hit) in hits.indexed) {
      if (hit.field == 0) continue;
      final duplicate = hits
          .take(index)
          .where((dart) => dart.field == hit.field && dart.factor == hit.factor)
          .length;
      final angle =
          (hit.field == 25
              ? index * 2.1
              : numbers.indexOf(hit.field) * math.pi / 10 - math.pi / 2) +
          duplicate * .055;
      final ring = hit.field == 25
          ? (hit.factor == 2 ? duplicate * 2.0 : 11.0)
          : switch (hit.factor) {
              2 => 166.0,
              3 => 103.0,
              _ => 133.0,
            };
      final tip =
          center +
          Offset(math.cos(angle), math.sin(angle)) * (playable * ring / 170);
      final tail =
          tip + Offset(unit * (.06 + .10 * (1 - progress)), -unit * .08);
      final outline = Paint()
        ..color = arena.background
        ..strokeWidth = unit * .018
        ..strokeCap = StrokeCap.round;
      final shaft = Paint()
        ..color = arena.textPrimary
        ..strokeWidth = unit * .007
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(tip, tail, outline);
      canvas.drawLine(tip, tail, shaft);
      canvas.drawCircle(tip, unit * .009, Paint()..color = arena.warning);
      canvas.drawCircle(tail, unit * .017, Paint()..color = arena.accent);
    }
  }

  @override
  bool shouldRepaint(_DartMarkers oldDelegate) =>
      oldDelegate.hits != hits ||
      oldDelegate.progress != progress ||
      oldDelegate.arena != arena;
}

class HitHighlightPainter extends CustomPainter {
  const HitHighlightPainter({
    required this.arena,
    required this.hit,
    required this.opacity,
  });

  final Arena arena;
  final DisplayHit hit;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * .485;
    final playable = radius * .815;
    final numbers = <int>[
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
    final center = Offset(size.width / 2, size.height / 2);
    final step = math.pi / 10;
    final index = numbers.indexOf(hit.field);
    final highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    void ring(double radial, double width, double start, double sweep) {
      final rect = Rect.fromCircle(center: center, radius: radial);
      highlight
        ..color = arena.accent.withValues(alpha: opacity * .24)
        ..strokeWidth = width + math.max(4, size.shortestSide * .012);
      canvas.drawArc(rect, start, sweep, false, highlight);
      highlight
        ..color = arena.warning.withValues(alpha: opacity * .92)
        ..strokeWidth = math.max(3, width * .54);
      canvas.drawArc(rect, start, sweep, false, highlight);
    }

    if (hit.field == 0) {
      ring(radius * .965, math.max(4, radius * .035), 0, math.pi * 2);
      return;
    }
    if (hit.field == 25) {
      if (hit.factor == 1) {
        ring(playable * 11.125 / 170, playable * 9.55 / 170, 0, math.pi * 2);
      } else {
        highlight
          ..style = PaintingStyle.fill
          ..color = arena.warning.withValues(alpha: opacity * .48);
        canvas.drawCircle(center, playable * 6.35 / 170, highlight);
        highlight
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(3, playable * .025)
          ..color = arena.warning.withValues(alpha: opacity * .96);
        canvas.drawCircle(center, playable * 6.35 / 170, highlight);
      }
      return;
    }

    final theta = index * step - math.pi / 2;
    final start = theta - step / 2;
    if (hit.factor == 1) {
      ring(playable * 57.5 / 170, playable * 83 / 170, start, step);
      ring(playable * 134.5 / 170, playable * 55 / 170, start, step);
    } else if (hit.factor == 2) {
      ring(playable * 166 / 170, playable * 8 / 170, start, step);
    } else {
      ring(playable * 103 / 170, playable * 8 / 170, start, step);
    }
  }

  @override
  bool shouldRepaint(HitHighlightPainter oldDelegate) =>
      oldDelegate.arena != arena ||
      oldDelegate.hit.field != hit.field ||
      oldDelegate.hit.factor != hit.factor ||
      oldDelegate.opacity != opacity;
}

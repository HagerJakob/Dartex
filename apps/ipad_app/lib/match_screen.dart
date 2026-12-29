import 'dart:async';
import 'dart:math';

import 'package:darts_core/match.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_design_system/personalization.dart';

import 'package:darts_storage/matches.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'cloud_auth.dart';
import 'players.dart';
import 'preferences.dart';
import 'supabase_controller_transport.dart';
import 'tv_match_snapshot.dart';

final matchStoreProvider = FutureProvider<MatchStore>(
  (ref) async => (await ref.watch(playerStoreProvider.future)) as MatchStore,
);
final liveProvider = AsyncNotifierProvider<LiveMatch, MatchLog?>(LiveMatch.new);

class LiveMatch extends AsyncNotifier<MatchLog?> {
  bool writing = false;
  @override
  Future<MatchLog?> build() async {
    final store = await ref.watch(matchStoreProvider.future);
    final saved = await store.current();
    return saved == null ? null : MatchLog.restore(saved);
  }

  Future<bool> write(BuildContext context, MatchLog? next) async {
    if (writing || !state.hasValue || state.isLoading) return false;
    writing = true;
    final previous = state.value;
    try {
      final store = await ref.read(matchStoreProvider.future);
      if (next == null) {
        await store.finish(
          previous!.snapshot,
          completed: previous.score.winner != null,
        );
      } else {
        await store.commitMatch(
          next.snapshot,
          expected: previous?.revision ?? -1,
        );
      }
      if (ref.mounted) {
        state = AsyncData(next);
      }
      final displayMatch = next ?? previous!;
      unawaited(_publishSnapshot(displayMatch, closed: next == null));
      return true;
    } catch (error) {
      if (error is StaleMatch && ref.mounted) {
        ref.invalidateSelf();
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                error is StaleMatch
                    ? 'Spiel wurde in einem anderen Tab geändert. Stand wird neu geladen.'
                    : 'Nicht gespeichert. Bitte Eingabe wiederholen.',
              ),
            ),
          );
      }
      return false;
    } finally {
      writing = false;
    }
  }

  Future<void> _publishSnapshot(MatchLog game, {required bool closed}) async {
    try {
      if (!await ref.read(cloudSessionProvider.future) || !ref.mounted) return;
      await ref
          .read(controllerTransportProvider)
          ?.publish(
            tvMatchSnapshot(
              game,
              closed: closed,
              appearance: ref.read(themeProvider).encode(),
            ),
          );
    } catch (_) {
      // Local storage has already committed; cloud failure must not block play.
    }
  }
}

class ReadError extends ConsumerWidget {
  const ReadError({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      const Text(
        'Matchspeicher nicht verfügbar. Öffne Dartex im normalen Browser und erlaube lokale Websitedaten.',
      ),
      OutlinedButton(
        onPressed: () {
          ref.invalidate(playerStoreProvider);
          ref.invalidate(liveProvider);
        },
        child: const Text('Neu laden'),
      ),
    ],
  );
}

class ResumeButton extends ConsumerWidget {
  const ResumeButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(liveProvider).value;
    if (log == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, Metrics.touch),
        ),
        onPressed: () => context.go('/match'),
        icon: const Icon(Icons.play_circle_outline),
        label: Text(
          log.score.winner == null
              ? 'Match fortsetzen · ${log.mode} · Leg ${log.score.leg}'
              : 'Ergebnis ansehen',
        ),
      ),
    );
  }
}

class MatchScreen extends ConsumerStatefulWidget {
  const MatchScreen({super.key});
  @override
  ConsumerState<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends ConsumerState<MatchScreen> {
  Timer? timer;
  MatchLog? scheduled;
  bool paused = false;
  final random = Random();
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void planBot(MatchLog? log) {
    if (log == scheduled) return;
    timer?.cancel();
    scheduled = log;
    if (log == null || !log.botTurn || paused) return;
    timer = Timer(const Duration(milliseconds: 1050), () {
      if (!mounted ||
          busy ||
          paused ||
          !ModalRoute.of(context)!.isCurrent ||
          ref.read(liveProvider).value != log) {
        return;
      }
      unawaited(submit(log.add(botThrow(log, random))));
    });
  }

  int factor = 1;
  bool busy = false;
  Future<void> submit(MatchLog? next) async {
    if (busy) return;
    setState(() => busy = true);
    final current = ref.read(liveProvider).value;
    final completedId = next == null && current?.score.winner != null
        ? current!.id
        : null;
    final success = await ref.read(liveProvider.notifier).write(context, next);
    if (!mounted) return;
    setState(() {
      busy = false;
      if (success) {
        factor = 1;
        paused = false;
      } else if (scheduled?.botTurn == true) {
        paused = true;
      }
    });
    if (success && next == null) {
      context.go(completedId == null ? '/' : '/verlauf/$completedId');
    }
  }

  Future<void> abort() async {
    timer?.cancel();
    scheduled = null;
    paused = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Match abbrechen?'),
        content: const Text('Danach kannst du dieses Match nicht fortsetzen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Weiterspielen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Abbrechen'),
          ),
        ],
      ),
    );
    if (mounted) {
      setState(() {
        paused = false;
        scheduled = null;
      });
    }
    if (ok == true && mounted) {
      await submit(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(liveProvider);
    final game = live.value;
    final a = context.arena;
    planBot(game);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Hauptmenü',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.home_outlined),
        ),
        title: game == null
            ? const Text('Match')
            : Text(
                '${game.mode} · Satz ${game.score.set} · Leg ${game.score.legInSet}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                ),
              ),
        actions: [
          if (game != null && game.score.winner == null)
            IconButton(
              tooltip: 'Match abbrechen',
              onPressed: busy ? null : abort,
              icon: const Icon(Icons.stop_circle_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: live.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(child: ReadError()),
          data: (log) {
            if (log == null) {
              return Center(
                child: FilledButton(
                  onPressed: () => context.go('/spiel'),
                  child: const Text('Neues Spiel'),
                ),
              );
            }
            final s = log.score;
            final win = s.winner != null;
            final route = log.finish;
            return LayoutBuilder(
              builder: (context, box) {
                final small = box.maxWidth < 600;
                final activeHeader =
                    (box.maxHeight * .205).clamp(112.0, 170.0) +
                    (log.cricket ? 44 : 0);
                final keyCount = log.cricket ? 4 : 6;
                final keyHeight =
                    ((box.maxHeight - (activeHeader + 6) - 124) / keyCount)
                        .clamp(58.0, 150.0);
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: small ? 8 : 18,
                    vertical: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, area) {
                          final active = s.active;
                          final unit = log.players.length == 1
                              ? area.maxWidth / 2
                              : max(
                                  82.0,
                                  (area.maxWidth -
                                          8 * (log.players.length - 1)) /
                                      (log.players.length + 1),
                                );
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                for (var i = 0; i < log.players.length; i++)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      right: i == log.players.length - 1
                                          ? 0
                                          : 8,
                                    ),
                                    child: AnimatedContainer(
                                      key: ValueKey(
                                        'player-box-${log.players[i].id}',
                                      ),
                                      duration:
                                          MediaQuery.disableAnimationsOf(
                                            context,
                                          )
                                          ? Duration.zero
                                          : const Duration(milliseconds: 220),
                                      curve: Metrics.curve,
                                      width: i == active ? unit * 2 : unit,
                                      height: i == active
                                          ? activeHeader
                                          : (activeHeader * .48).clamp(
                                              68.0,
                                              90.0,
                                            ),
                                      child: _PlayerBox(
                                        log,
                                        i,
                                        compact: i != active,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 6),
                      if (win) ...[
                        const SizedBox(height: 20),
                        Icon(
                          Icons.emoji_events_rounded,
                          size: 64,
                          color: a.warning,
                        ),
                        Text(
                          s.notice,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 32,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: busy ? null : () => submit(null),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, Metrics.touch),
                          ),
                          child: const Text('Ergebnis bestätigen'),
                        ),
                      ] else ...[
                        SizedBox(
                          height: 68,
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Row(
                                  children: [
                                    for (var j = 0; j < 3; j++)
                                      Expanded(
                                        child: Container(
                                          height: 60,
                                          margin: EdgeInsets.only(
                                            right: j == 2 ? 8 : 6,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                            horizontal: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: j < s.turn.length
                                                ? a.primary
                                                : a.glass,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            border: Border.all(
                                              color: j < s.turn.length
                                                  ? a.primary
                                                  : a.border,
                                            ),
                                          ),
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                j < s.turn.length
                                                    ? s.turn[j].label
                                                    : '${j + 1}',
                                                style: TextStyle(
                                                  fontSize: 25,
                                                  fontWeight: FontWeight.w900,
                                                  color: j < s.turn.length
                                                      ? ink(
                                                          a.primary,
                                                          a.textPrimary,
                                                        )
                                                      : a.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Container(
                                  height: 60,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: route.isEmpty ? null : a.glass,
                                    borderRadius: BorderRadius.circular(16),
                                    border: route.isEmpty
                                        ? null
                                        : Border.all(color: a.border),
                                  ),
                                  child: route.isEmpty
                                      ? const SizedBox.shrink()
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'FINISH',
                                              style: TextStyle(
                                                fontSize: 11,
                                                letterSpacing: 1.4,
                                                color: a.textSecondary,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerRight,
                                              child: Text(
                                                route
                                                    .map((h) => h.label)
                                                    .join('  ·  '),
                                                style: TextStyle(
                                                  fontSize: 22,
                                                  color: a.textPrimary,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (log.botTurn)
                          SizedBox(
                            height: keyHeight * keyCount,
                            child: Center(
                              child: paused
                                  ? FilledButton(
                                      onPressed: () {
                                        setState(() {
                                          paused = false;
                                          scheduled = null;
                                        });
                                      },
                                      child: const Text('Bot fortsetzen'),
                                    )
                                  : Text(
                                      '${log.players[s.active].name} wirft …',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          )
                        else ...[
                          SizedBox(
                            height: keyHeight,
                            child: Row(
                              children: [
                                for (var k = 1; k <= 3; k++)
                                  keyButton(
                                    ['', 'Single', 'Double', 'Triple'][k],
                                    () => setState(() => factor = k),
                                    active: factor == k,
                                  ),
                              ],
                            ),
                          ),
                          for (final row
                              in (log.cricket
                                  ? const [
                                      [20, 19, 18],
                                      [17, 16, 15],
                                    ]
                                  : const [
                                      [1, 2, 3, 4, 5],
                                      [6, 7, 8, 9, 10],
                                      [11, 12, 13, 14, 15],
                                      [16, 17, 18, 19, 20],
                                    ]))
                            SizedBox(
                              height: keyHeight,
                              child: Row(
                                children: [
                                  for (final n in row)
                                    keyButton(
                                      '$n',
                                      () => submit(log.add(Hit(n, factor))),
                                      number: true,
                                    ),
                                ],
                              ),
                            ),
                          SizedBox(
                            height: keyHeight,
                            child: Row(
                              children: [
                                for (final h in [Hit(0), Hit(25), Hit(25, 2)])
                                  keyButton(h.label, () => submit(log.add(h))),
                              ],
                            ),
                          ),
                        ],
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.notice.isNotEmpty && !win
                                  ? s.notice
                                  : 'Ziel · ${log.setsToWin} S / ${log.target} L',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: a.textSecondary),
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: a.textPrimary,
                              minimumSize: const Size(0, 52),
                            ),
                            onPressed: busy || s.lastHuman == null
                                ? null
                                : () => submit(log.undoHuman()),
                            icon: const Icon(Icons.undo),
                            label: const Text('Zurücknehmen'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget keyButton(
    String label,
    VoidCallback action, {
    bool active = false,
    bool number = false,
  }) {
    final a = context.arena;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: active
                ? a.primary
                : number
                ? a.glassSurface.withValues(
                    alpha: (a.opacity + .08).clamp(0, 1),
                  )
                : a.glass,
            foregroundColor: active
                ? ink(a.primary, a.textPrimary)
                : a.textPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, double.infinity),
            shape: RoundedRectangleBorder(
              side: BorderSide(color: a.border),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: busy ? null : action,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: number ? 38 : 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerBox extends StatelessWidget {
  const _PlayerBox(this.game, this.index, {required this.compact});
  final MatchLog game;
  final int index;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    final s = game.score;
    final player = game.players[index];
    final active = s.active == index;
    final color = Color(player.color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? color : a.border,
          width: active ? 2 : 1,
        ),
        gradient: LinearGradient(
          colors: [active ? color.withValues(alpha: .21) : a.glass, a.glass],
        ),
      ),
      child: compact
          ? Column(
              children: [
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          player.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: a.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (!s.opened[index])
                        const Text('IN', style: TextStyle(fontSize: 10)),
                    ],
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${s.points[index]}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        height: 1,
                        color: a.textPrimary,
                        fontSize: 72,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'L ${s.legs[index]}  ·  S ${s.sets[index]}  ·  Ø ${s.average(index).toStringAsFixed(1)}',
                      style: TextStyle(
                        color: a.textSecondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      color: a.textPrimary,
                      size: 18,
                    ),
                    Expanded(
                      child: Text(
                        player.name,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: a.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!s.opened[index]) const Text('IN'),
                  ],
                ),
                Expanded(
                  child: FittedBox(
                    child: Text(
                      '${s.points[index]}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        height: 1,
                        color: a.textPrimary,
                        fontSize: 84,
                      ),
                    ),
                  ),
                ),
                if (game.cricket)
                  Row(
                    children: [
                      for (final (j, n) in cricketTargets.indexed)
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              children: [
                                Text(
                                  n == 25 ? 'B' : n.toString(),
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  ['·', '/', '×', '⊗'][s.marks[index][j]],
                                  style: const TextStyle(
                                    fontSize: 17,
                                    height: 1.1,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'L ${s.legs[index]}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'S ${s.sets[index]}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      'Ø ${s.average(index).toStringAsFixed(1)}',
                      style: TextStyle(
                        color: a.textSecondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

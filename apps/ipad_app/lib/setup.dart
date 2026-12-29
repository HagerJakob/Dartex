import 'preferences.dart';

import 'dart:math';

import 'package:darts_core/match.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_models/player.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'match_screen.dart';
import 'players.dart';

const _botLevelNames = [
  'Einsteiger',
  'Gelegenheit',
  'Freizeit',
  'Verein',
  'Erfahren',
  'Ligaspieler',
  'Fortgeschritten',
  'Experte',
  'Profi',
];

typedef _Seat = ({Player player, int level});

class GameSetup extends ConsumerStatefulWidget {
  const GameSetup({super.key});
  @override
  ConsumerState<GameSetup> createState() => _SetupState();
}

class _SetupState extends ConsumerState<GameSetup> {
  String mode = '501', custom = '701';
  int count = 2, legs = 1, sets = 1;
  bool doubleIn = false, doubleOut = true, best = false, starting = false;
  late final seats = List.generate(4, (i) => guest(i, 'Gast ${i + 1}'));
  _Seat guest(int i, String name) => (
    player: Player(
      id: 'guest-${const Uuid().v4()}',
      name: name,
      color: ref.read(themeProvider).activePlayer.toARGB32(),
    ),
    level: 0,
  );
  Future<void> choose(int i) async {
    final current = seats[i];
    var level = max(1, current.level);
    var bot = current.level > 0;
    var name = current.player.id.startsWith('guest-')
        ? current.player.name
        : 'Gast ${i + 1}';
    final result = await showDialog<_Seat>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          final a = ctx.arena;
          return AlertDialog(
            scrollable: true,
            title: Text('Platz ${i + 1}'),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Options(
                    ['Spieler', 'Bot'],
                    bot ? 'Bot' : 'Spieler',
                    (v) => refresh(() => bot = v == 'Bot'),
                  ),
                  const SizedBox(height: 18),
                  if (bot) ...[
                    Text(
                      'Stufe $level von 9 · ${_botLevelNames[level - 1]}',
                      style: Theme.of(ctx).textTheme.headlineSmall,
                    ),
                    Slider(
                      value: level.toDouble(),
                      min: 1,
                      max: 9,
                      divisions: 8,
                      label: '$level',
                      onChanged: (v) => refresh(() => level = v.round()),
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [Text('Einsteiger'), Text('Profi')],
                    ),
                  ] else ...[
                    TextFormField(
                      initialValue: name,
                      onChanged: (v) => name = v,
                      maxLength: 22,
                      decoration: const InputDecoration(labelText: 'Gastname'),
                    ),
                    Roster(
                      builder: (players) => Column(
                        children: [
                          for (final p in players)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              enabled: !seats
                                  .take(count)
                                  .indexed
                                  .any(
                                    (e) => e.$1 != i && e.$2.player.id == p.id,
                                  ),
                              leading: PlayerBadge(p, radius: 20),
                              title: Text(p.name),
                              subtitle: p.nickname.isEmpty
                                  ? null
                                  : Text(p.nickname),
                              onTap: () =>
                                  Navigator.pop(ctx, (player: p, level: 0)),
                            ),
                          if (players.isEmpty)
                            Text(
                              'Profile kannst du unter „Spieler“ anlegen.',
                              style: TextStyle(color: a.textSecondary),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(foregroundColor: a.textPrimary),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Abbrechen'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(
                  ctx,
                  bot
                      ? (
                          player: Player(
                            id: 'bot-${const Uuid().v4()}',
                            name: 'Bot $level',
                            color: a.accent.toARGB32(),
                          ),
                          level: level,
                        )
                      : guest(
                          i,
                          name.trim().isEmpty ? 'Gast ${i + 1}' : name.trim(),
                        ),
                ),
                child: Text(bot ? 'Bot wählen' : 'Übernehmen'),
              ),
            ],
          );
        },
      ),
    );
    if (mounted && result != null) {
      setState(() => seats[i] = result);
    }
  }

  void move(int from, int to) => setState(() {
    seats.insert(to, seats.removeAt(from));
  });
  void shuffle() {
    final order = seats.take(count).toList();
    do {
      order.shuffle();
    } while (order.first == seats.first &&
        order.indexed.every((e) => seats[e.$1] == e.$2));
    setState(() => seats.setRange(0, count, order));
  }

  Widget slot(int i) {
    final seat = seats[i];
    final p = seat.player;
    final a = context.arena;
    final face = seat.level == 0
        ? PlayerBadge(p, radius: 32)
        : CircleAvatar(
            radius: 37,
            backgroundColor: Color(p.color),
            child: Icon(
              Icons.smart_toy_outlined,
              size: 36,
              color: ink(Color(p.color), a.textPrimary),
            ),
          );
    return DragTarget<int>(
      onWillAcceptWithDetails: (d) => d.data != i,
      onAcceptWithDetails: (d) => move(d.data, i),
      builder: (ctx, candidates, _) {
        return Draggable<int>(
          data: i,
          maxSimultaneousDrags: 1,
          feedback: Material(type: MaterialType.transparency, child: face),
          childWhenDragging: const SizedBox(height: 122),
          child: InkWell(
            onTap: () => choose(i),
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : a.duration,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: candidates.isEmpty ? null : a.glass,
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      face,
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: a.textPrimary,
                          foregroundColor: a.background,
                          child: Text('${i + 1}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Icon(Icons.drag_indicator, size: 17),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget counter(String title, int target, ValueChanged<int> update) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: 'Weniger $title',
          onPressed: target > 1 ? () => update(target - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 32,
          child: Text(
            '${best ? 2 * target - 1 : target}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          tooltip: 'Mehr $title',
          onPressed: target < 11 ? () => update(target + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(liveProvider);
    final a = context.arena;
    final n = int.tryParse(custom);
    final invalid = mode == 'Custom' && (n == null || n < 101 || n > 1001);
    final allBots = seats.take(count).every((s) => s.level > 0);
    Widget panel(String label, List<Widget> children) => GlassCard(
      inset: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: Metrics.label),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
    final selection = panel('01   /   SPIELMODUS', [
      _Options([...gameModes, 'Custom'], mode, (v) => setState(() => mode = v)),
      if (mode == 'Custom')
        Column(
          children: [
            TextFormField(
              initialValue: custom,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              onChanged: (v) => setState(() => custom = v),
              decoration: InputDecoration(
                labelText: 'Startpunkte · 101 bis 1001',
                alignLabelWithHint: true,
                errorText: invalid ? '101 bis 1001 eingeben' : null,
              ),
            ),
            if (!invalid) ...[
              Slider(
                value: n!.toDouble(),
                min: 101,
                max: 1001,
                divisions: 900,
                label: '$n',
                onChanged: (v) => setState(() => custom = v.round().toString()),
              ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text('101'), Text('1001')],
              ),
            ],
          ],
        )
      else
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            mode == 'Cricket'
                ? '15 bis 20 und Bull schließen.'
                : 'Von $mode Startpunkten auf genau null.',
          ),
        ),
      if (mode != 'Cricket')
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            for (final entry in [
              ('Double In', doubleIn),
              ('Double Out', doubleOut),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(entry.$1),
                  Switch(
                    value: entry.$2,
                    onChanged: (v) => setState(() {
                      if (entry.$1 == 'Double In') {
                        doubleIn = v;
                      } else {
                        doubleOut = v;
                      }
                    }),
                  ),
                ],
              ),
          ],
        ),
    ]);
    final people = panel('02   /   SPIELER', [
      _Options(
        ['1', '2', '3', '4'],
        '$count',
        (v) => setState(() {
          count = int.parse(v);
          if (count > 2) best = false;
          for (var j = 0; j < count; j++) {
            if (seats.take(j).any((s) => s.player.id == seats[j].player.id)) {
              seats[j] = guest(j, 'Gast ${j + 1}');
            }
          }
        }),
      ),
      const SizedBox(height: 14),
      LayoutBuilder(
        builder: (context, box) {
          final cols = min(count, box.maxWidth < 360 ? 2 : 4);
          return Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < count; i++)
                SizedBox(width: box.maxWidth / cols, child: slot(i)),
            ],
          );
        },
      ),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Tippen zum Wählen · Ziehen zum Sortieren',
            style: TextStyle(fontSize: 13),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: a.textPrimary),
            onPressed: count > 1 ? shuffle : null,
            icon: const Icon(Icons.shuffle),
            label: const Text('Zufällig'),
          ),
        ],
      ),
      if (allBots) const Text('Mindestens ein Platz muss ein Spieler sein.'),
    ]);

    final rules = panel('03   /   FORMAT', [
      _Options(
        ['First to', 'Best of'],
        best ? 'Best of' : 'First to',
        (v) => setState(() => best = v == 'Best of'),
        disableLast: count > 2,
      ),
      counter('Sätze', sets, (v) => setState(() => sets = v)),
      counter('Legs pro Satz', legs, (v) => setState(() => legs = v)),
      Text(
        count > 2
            ? 'Ab drei Spielern gilt First to.'
            : best
            ? 'Best of ${2 * sets - 1} ${sets == 1 ? 'Satz' : 'Sätzen'} · je Best of ${2 * legs - 1} ${legs == 1 ? 'Leg' : 'Legs'}'
            : 'First to $sets ${sets == 1 ? 'Satz' : 'Sätze'} · je First to $legs ${legs == 1 ? 'Leg' : 'Legs'}',
        style: TextStyle(color: a.textSecondary),
      ),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < 860
              ? Column(
                  children: [
                    selection,
                    const SizedBox(height: 14),
                    people,
                    const SizedBox(height: 14),
                    rules,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          selection,
                          const SizedBox(height: 16),
                          rules,
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: people),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        if (live.hasError)
          const ReadError()
        else if (live.isLoading)
          const LinearProgressIndicator()
        else if (live.value != null)
          const ResumeButton()
        else
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 60)),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text(
              'Match starten',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            onPressed: invalid || allBots || starting
                ? null
                : () async {
                    setState(() => starting = true);
                    final next = MatchLog(
                      id: const Uuid().v4(),
                      players: [for (final s in seats.take(count)) s.player],
                      bots: [for (final s in seats.take(count)) s.level],
                      mode: mode == 'Custom' ? n.toString() : mode,
                      doubleIn: mode != 'Cricket' && doubleIn,
                      doubleOut: doubleOut,
                      target: legs,
                      setsToWin: sets,
                      bestOf: best,
                    );
                    final ok = await ref
                        .read(liveProvider.notifier)
                        .write(context, next);
                    if (!mounted) return;
                    setState(() => starting = false);
                    if (ok && context.mounted) {
                      context.go('/match');
                    }
                  },
          ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: a.textPrimary),
          onPressed: () => context.go('/'),
          child: const Text('Zum Hauptmenü'),
        ),
      ],
    );
  }
}

class _Options extends StatelessWidget {
  const _Options(
    this.labels,
    this.choice,
    this.onTap, {
    this.disableLast = false,
  });
  final List<String> labels;
  final String choice;
  final ValueChanged<String> onTap;
  final bool disableLast;
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: a.background.withValues(alpha: .62),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final label in labels)
            Expanded(
              child: Semantics(
                selected: choice == label,
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    backgroundColor: choice == label ? a.primary : null,
                    foregroundColor: choice == label
                        ? ink(a.primary, a.textPrimary)
                        : a.textPrimary,
                  ),
                  onPressed: disableLast && label == labels.last
                      ? null
                      : () => onTap(label),
                  child: FittedBox(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

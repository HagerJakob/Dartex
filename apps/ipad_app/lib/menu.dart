import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_design_system/menu.dart';

enum Section {
  game(
    'spiel',
    'Neues Spiel',
    Icons.sports_score_rounded,
    'Wähle einen Modus für die Vorschau.',
  ),
  players(
    'spieler',
    'Spieler',
    Icons.people_outline_rounded,
    'Hier kannst du später Spielerprofile anlegen und für ein Match auswählen.',
  ),
  tournaments(
    'turniere',
    'Turniere',
    Icons.emoji_events_outlined,
    'Hier findest du später Teilnehmer, Spielpläne und Ergebnisse deiner Turniere.',
  ),
  stats(
    'statistik',
    'Statistik',
    Icons.bar_chart_rounded,
    'Nach den ersten Spielen siehst du hier deinen Average und deine Checkout-Quote.',
  ),
  history(
    'verlauf',
    'Verlauf',
    Icons.history_rounded,
    'Abgeschlossene Matches erscheinen später mit Datum und Ergebnis.',
  ),
  settings(
    'einstellungen',
    'Einstellungen',
    Icons.tune_rounded,
    'Farben, Glas und Bewegung anpassen.',
  );

  const Section(this.path, this.title, this.icon, this.hint);
  final String path, title, hint;
  final IconData icon;
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.status, this.section});
  final String status;
  final Section? section;
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    final width = MediaQuery.sizeOf(context).width;
    final tight = width < 600;
    final gap = tight ? 12.0 : Metrics.gap;
    void open(Section page) => context.go('/${page.path}');
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-.62, .48),
            radius: 1.04,
            colors: [
              Color.lerp(a.surface, a.inactivePlayer, a.glow)!,
              a.surface,
              a.background,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              key: ValueKey(section),
              padding: EdgeInsets.symmetric(
                horizontal: tight ? 16 : width * .032,
                vertical: 16,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (section != null)
                          IconButton(
                            tooltip: 'Hauptmenü',
                            onPressed: () => context.go('/'),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              child: Text(
                                'DARTEX',
                                style: TextStyle(
                                  color: a.textPrimary,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w900,
                                  fontSize: tight ? 24 : 34,
                                  letterSpacing: -1,
                                ),
                              ),
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: a.textPrimary,
                            minimumSize: const Size(0, Metrics.touch),
                          ),
                          icon: const Icon(Icons.cast_rounded),
                          label: const Text('TV'),
                          onPressed: () => context.go('/tv'),
                        ),
                        IconButton(
                          tooltip: 'Einstellungen',
                          constraints: const BoxConstraints(
                            minWidth: Metrics.touch,
                            minHeight: Metrics.touch,
                          ),
                          onPressed: () => open(Section.settings),
                          icon: const Icon(Icons.tune_rounded),
                        ),
                      ],
                    ),
                    SizedBox(height: gap),
                    if (section case final page?)
                      _Detail(page: page)
                    else ...[
                      const _HeroPanel(),
                      SizedBox(height: gap * 1.2),
                      LayoutBuilder(
                        builder: (context, box) {
                          final count = box.maxWidth >= 780
                              ? 4
                              : box.maxWidth >= 300
                              ? 2
                              : 1;
                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              for (final page in Section.values.skip(1).take(4))
                                SizedBox(
                                  width:
                                      (box.maxWidth - gap * (count - 1)) /
                                      count,
                                  child: GlassTile(
                                    title: page.title,
                                    icon: page.icon,
                                    onTap: () => open(page),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      SizedBox(height: gap),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: a.textSecondary,
                            minimumSize: const Size(0, Metrics.touch),
                          ),
                          onPressed: () => context.go('/tv'),
                          icon: const Icon(Icons.tv_rounded),
                          label: Text(status),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel();
  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    final tight = MediaQuery.sizeOf(context).width < 600;
    final size = MediaQuery.sizeOf(context);
    final h = (size.height * (size.width < 850 ? .405 : .50)).clamp(
      240.0,
      590.0,
    );
    return GlassCard(
      inset: 0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Metrics.radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(.56, 0),
                    radius: .85,
                    colors: [
                      a.accent.withValues(alpha: a.glow.clamp(0, 1)),
                      a.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, box) {
                  final d = (box.maxHeight * .97).clamp(
                    0.0,
                    box.maxWidth * (tight ? .8 : .54),
                  );
                  return Stack(
                    children: [
                      Positioned(
                        right: tight ? -d * .40 : box.maxWidth * .046,
                        top: (box.maxHeight - d) / 2,
                        width: d,
                        height: d,
                        child: RepaintBoundary(
                          child: CustomPaint(painter: TargetArt(a)),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (tight)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [a.surface, a.surface.withValues(alpha: .12)],
                    ),
                  ),
                ),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: h),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: tight ? 20 : size.width * .05,
                  vertical: 26,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 26, height: 4, color: a.accent),
                        const SizedBox(width: 12),
                        Text(
                          'SPIELBEREICH',
                          style: Metrics.label.copyWith(color: a.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Game on.',
                      style: TextStyle(
                        fontSize: (size.width * .081).clamp(42.0, 116.0),
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: -2,
                        color: a.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: Size(tight ? 184 : 228, tight ? 56 : 64),
                      ),
                      onPressed: () => context.go('/spiel'),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text(
                        'Neues Spiel',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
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
    );
  }
}

class _Detail extends StatefulWidget {
  const _Detail({required this.page});
  final Section page;
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  static const modes = {
    '501': 'Von 501 Punkten auf genau null.',
    '301': 'Die kurze Variante mit 301 Startpunkten.',
    'Cricket': 'Schließe die Felder 15 bis 20 und das Bull.',
  };
  String mode = '501';
  final names = ['Gast 1', 'Gast 2', 'Gast 3', 'Gast 4'];
  final selected = <int>{0, 1};
  Future<void> rename(int i) async {
    var name = names[i];
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gast umbenennen'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          maxLength: 18,
          onChanged: (value) => name = value,
          onFieldSubmitted: (value) => Navigator.pop(ctx, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, name),
            child: const Text('Übernehmen'),
          ),
        ],
      ),
    );
    if (mounted && result != null && result.trim().isNotEmpty) {
      setState(() => names[i] = result.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.page;
    final a = context.arena;
    final small = MediaQuery.sizeOf(context).width < 600;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : a.duration;
    return GlassCard(
      inset: small ? 16 : Metrics.pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            p.title,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: small ? 30 : 42,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 24),
          if (p != Section.game)
            Text(p.hint, style: TextStyle(color: a.textSecondary, fontSize: 17))
          else ...[
            const Text('SPIELMODUS', style: Metrics.label),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: a.background.withValues(alpha: .52),
                borderRadius: BorderRadius.circular(48),
                border: Border.all(color: a.border),
              ),
              child: Row(
                children: [
                  for (final name in modes.keys)
                    Expanded(
                      child: Semantics(
                        selected: mode == name,
                        child: AnimatedContainer(
                          duration: duration,
                          curve: Metrics.curve,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(44),
                            gradient: LinearGradient(
                              colors: [
                                a.primary.withValues(
                                  alpha: mode == name ? 1 : 0,
                                ),
                                a.primary.withValues(
                                  alpha: mode == name ? 1 : 0,
                                ),
                              ],
                            ),
                            boxShadow: mode == name
                                ? [
                                    BoxShadow(
                                      color: a.accent.withValues(alpha: a.glow),
                                      blurRadius: 18,
                                    ),
                                  ]
                                : [],
                          ),
                          child: TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              minimumSize: Size(0, small ? 56 : 78),
                              foregroundColor: mode == name
                                  ? ink(a.primary, a.textPrimary)
                                  : a.textSecondary,
                            ),
                            onPressed: () => setState(() => mode = name),
                            child: FittedBox(
                              child: Text(
                                name,
                                style: TextStyle(
                                  fontSize: small ? 18 : 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              modes[mode]!,
              style: TextStyle(color: a.textSecondary, fontSize: 16),
            ),
            const SizedBox(height: 32),
            Text(
              'SPIELER   /   ${selected.length} AKTIV',
              style: Metrics.label,
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, box) {
                final cols = box.maxWidth < 520 ? 2 : 4;
                return Wrap(
                  runSpacing: 12,
                  children: [
                    for (var i = 0; i < names.length; i++)
                      SizedBox(
                        width: box.maxWidth / cols,
                        child: Column(
                          children: [
                            Semantics(
                              selected: selected.contains(i),
                              button: true,
                              label: names[i],
                              child: InkWell(
                                borderRadius: BorderRadius.circular(36),
                                onTap: () => setState(() {
                                  if (!selected.add(i) && selected.length > 1) {
                                    selected.remove(i);
                                  }
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: AnimatedContainer(
                                    duration: duration,
                                    curve: Metrics.curve,
                                    width: small ? 72 : 100,
                                    height: small ? 72 : 100,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: selected.contains(i)
                                          ? a.activePlayer
                                          : a.glass,
                                      border: Border.all(
                                        color: selected.contains(i)
                                            ? a.secondary
                                            : a.border,
                                        width: 2,
                                      ),
                                      boxShadow: selected.contains(i)
                                          ? [
                                              BoxShadow(
                                                blurRadius: 24,
                                                color: a.activePlayer
                                                    .withValues(alpha: a.glow),
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: selected.contains(i)
                                        ? Text(
                                            '${selected.toList().indexOf(i) + 1}',
                                            style: TextStyle(
                                              color: ink(
                                                a.activePlayer,
                                                a.textPrimary,
                                              ),
                                              fontSize: 32,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          )
                                        : Icon(
                                            Icons.person_add_alt_1_rounded,
                                            color: a.textSecondary,
                                            size: 30,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: a.textPrimary,
                                minimumSize: const Size(0, 48),
                              ),
                              onPressed: () => rename(i),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: Text(
                                names[i],
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Die Zahl zeigt die Wurfreihenfolge. Tippe auf einen Namen, um ihn zu ändern.',
              style: TextStyle(color: a.textSecondary),
            ),
            const SizedBox(height: 8),
            const Text(
              'Vorschau · Gäste werden nur für diese Auswahl gespeichert.',
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () => context.go('/'),
            style: OutlinedButton.styleFrom(
              foregroundColor: a.textPrimary,
              minimumSize: const Size(0, Metrics.touch),
            ),
            child: const Text('Zum Hauptmenü'),
          ),
        ],
      ),
    );
  }
}

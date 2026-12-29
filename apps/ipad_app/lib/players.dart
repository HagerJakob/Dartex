import 'dart:convert';
import 'dart:ui' as ui;

import 'package:country_picker/country_picker.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:darts_models/player.dart';
import 'package:darts_storage/players.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import 'preferences.dart';
import 'settings.dart' show ColorPicker;

final playerStoreProvider = FutureProvider<PlayerStore>((ref) async {
  final db = await openPlayers();
  if (!ref.mounted) {
    await db.close();
    throw StateError('Beendet');
  }
  ref.onDispose(db.close);
  return db;
});
final rosterProvider = FutureProvider<List<Player>>((ref) async {
  final db = await ref.watch(playerStoreProvider.future);
  return db.list();
});

const avatars = [
  Icons.person_rounded,
  Icons.bolt_rounded,
  Icons.local_fire_department_rounded,
  Icons.rocket_launch_rounded,
  Icons.diamond_rounded,
  Icons.sports_esports_rounded,
];

class PlayerBadge extends StatelessWidget {
  const PlayerBadge(this.player, {super.key, this.radius = 32});
  final Player player;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final color = Color(player.color);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(width: 2, color: color),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: context.arena.glow),
            blurRadius: 18,
          ),
        ],
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color,
        foregroundImage: player.photo == null
            ? null
            : MemoryImage(base64Decode(player.photo!)),
        child: Icon(
          avatars[player.avatar % avatars.length],
          color: ink(color, context.arena.textPrimary),
          size: radius * 1.25,
        ),
      ),
    );
  }
}

class Roster extends ConsumerWidget {
  const Roster({super.key, required this.builder});
  final Widget Function(List<Player>) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(rosterProvider);
    return state.when(
      data: (players) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ref.watch(playerStoreProvider).value?.singleTab == true)
            const Text('Öffne Dartex zum Bearbeiten nur in einem Tab.'),
          builder(players),
        ],
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Lokale Profile sind nicht verfügbar. Gäste bleiben nutzbar.',
          ),
          TextButton(
            onPressed: () {
              ref.invalidate(playerStoreProvider);
            },
            child: const Text('Erneut versuchen'),
          ),
        ],
      ),
    );
  }
}

class PlayerHub extends ConsumerStatefulWidget {
  const PlayerHub({super.key});
  @override
  ConsumerState<PlayerHub> createState() => _PlayerHubState();
}

class _PlayerHubState extends ConsumerState<PlayerHub> {
  String query = '';
  bool onlyStars = false;
  Future<void> edit([Player? p]) async {
    await showDialog<void>(context: context, builder: (_) => _Editor(p));
  }

  Future<void> change(Player p, bool delete) async {
    if (delete) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Profil löschen?'),
          content: Text(
            'Das lokale Profil von ${p.name} samt Bild wird dauerhaft entfernt.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Löschen'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    try {
      final db = await ref.read(playerStoreProvider.future);
      if (delete) {
        await db.remove(p.id);
      } else {
        await db.save(p.copyWith(favorite: !p.favorite));
      }
      if (mounted) {
        ref.invalidate(rosterProvider);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil konnte nicht geändert werden.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Roster(
          builder: (players) {
            final shown = players
                .where(
                  (p) =>
                      (!onlyStars || p.favorite) &&
                      '${p.name} ${p.nickname}'.toLowerCase().contains(query),
                )
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 12,
                  children: [
                    Text(
                      'Spieler',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: a.textPrimary,
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => edit(),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Neues Profil'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(176, Metrics.touch),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (players.isEmpty)
                  const GlassCard(
                    child: Column(
                      children: [
                        Icon(Icons.groups_rounded, size: 60),
                        SizedBox(height: 16),
                        Text(
                          'Dein erster Spieler',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 24,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Lege ein Profil an, um es bei jedem Spiel wieder auszuwählen. Gäste kannst du direkt im Spiel hinzufügen.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          onChanged: (value) => setState(
                            () => query = value.trim().toLowerCase(),
                          ),
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search),
                            hintText: 'Name oder Spitzname',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(28),
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Nur Favoriten',
                        isSelected: onlyStars,
                        onPressed: () => setState(() => onlyStars = !onlyStars),
                        icon: Icon(
                          onlyStars
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: onlyStars ? a.warning : a.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (shown.isEmpty) const Text('Keine passenden Profile.'),
                  LayoutBuilder(
                    builder: (context, box) {
                      final count = (box.maxWidth / 320).floor().clamp(1, 4);
                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          for (final p in shown)
                            SizedBox(
                              width: (box.maxWidth - 16 * (count - 1)) / count,
                              child: GlassCard(
                                inset: 18,
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          p.country.isEmpty
                                              ? 'DARTEX'
                                              : '${p.flag}  ${p.country}',
                                          style: Metrics.label,
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          tooltip: p.favorite
                                              ? 'Favorit entfernen'
                                              : 'Als Favorit markieren',
                                          onPressed: () => change(p, false),
                                          icon: Icon(
                                            p.favorite
                                                ? Icons.star_rounded
                                                : Icons.star_outline_rounded,
                                            color: p.favorite
                                                ? a.warning
                                                : a.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    PlayerBadge(p, radius: 42),
                                    const SizedBox(height: 12),
                                    Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 24,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      p.nickname.isEmpty ? ' ' : p.nickname,
                                      style: TextStyle(color: a.textSecondary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 16),
                                    Divider(color: a.border),
                                    Row(
                                      children: [
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            foregroundColor: a.textPrimary,
                                          ),
                                          icon: const Icon(Icons.edit_outlined),
                                          label: const Text('Bearbeiten'),
                                          onPressed: () => edit(p),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          tooltip: 'Profil löschen',
                                          onPressed: () => change(p, true),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Profile und Bilder bleiben in diesem Browser auf diesem Gerät.',
                ),
              ],
            );
          },
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => context.go('/'),
            style: TextButton.styleFrom(
              foregroundColor: a.textPrimary,
              minimumSize: const Size(0, Metrics.touch),
            ),
            child: const Text('Zum Hauptmenü'),
          ),
        ),
      ],
    );
  }
}

String countryName(Country c) =>
    CountryLocalizations(const Locale('de'))
        .countryName(countryCode: c.countryCode) ??
    c.name;
Future<String?> chooseCountry(BuildContext context) async {
  final countries = CountryService().getAll()
    ..sort((a, b) => countryName(a).compareTo(countryName(b)));
  var search = '';
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, refresh) {
        final filtered = countries
            .where(
              (c) =>
                  countryName(c).toLowerCase().contains(search) ||
                  c.countryCode.toLowerCase().startsWith(search),
            )
            .toList();
        return AlertDialog(
          title: const Text('Nationalität'),
          content: SizedBox(
            width: 380,
            height: 390,
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Land suchen',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) =>
                      refresh(() => search = v.trim().toLowerCase()),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, index) {
                      final c = filtered[index];
                      return ListTile(
                        leading: Text(c.flagEmoji),
                        title: Text(countryName(c)),
                        onTap: () => Navigator.pop(ctx, c.countryCode),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: const Text('Ohne Angabe'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Abbrechen'),
            ),
          ],
        );
      },
    ),
  );
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.initial);
  final Player? initial;
  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  final form = GlobalKey<FormState>();
  late Player p;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    p =
        widget.initial ??
        Player(
          id: const Uuid().v4(),
          name: '',
          color: ref.read(themeProvider).activePlayer.toARGB32(),
        );
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final db = await ref.read(playerStoreProvider.future);
      await db.save(
        p.copyWith(name: p.name.trim(), nickname: p.nickname.trim()),
      );
      if (mounted) {
        ref.invalidate(rosterProvider);
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'Speichern fehlgeschlagen. Prüfe den Browserspeicher.';
        });
      }
    }
  }

  Future<void> photo() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file == null) return;
      if (await file.length() > 12000000) {
        throw const FormatException();
      }
      final codec = await ui.instantiateImageCodec(
        await file.readAsBytes(),
        targetWidth: 256,
        allowUpscaling: false,
      );
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          if (bytes == null || bytes.lengthInBytes > 800000) {
            throw const FormatException();
          }
          if (mounted) {
            p = p.copyWith(
              photo: base64Encode(
                bytes.buffer.asUint8List(
                  bytes.offsetInBytes,
                  bytes.lengthInBytes,
                ),
              ),
            );
          }
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      error =
          'Bild nicht lesbar oder zu groß. Bitte ein kleineres Foto wählen.';
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.arena;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          widget.initial == null ? 'Neues Profil' : 'Profil bearbeiten',
        ),
        content: SizedBox(
          width: 450,
          child: AbsorbPointer(
            absorbing: busy,
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PlayerBadge(p, radius: 36),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: a.textPrimary),
                    onPressed: photo,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Foto wählen'),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (var i = 0; i < avatars.length; i++)
                        IconButton(
                          tooltip: 'Avatar ${i + 1}',
                          style: IconButton.styleFrom(
                            backgroundColor: p.photo == null && p.avatar == i
                                ? Color(p.color)
                                : a.glass,
                            foregroundColor: p.photo == null && p.avatar == i
                                ? ink(Color(p.color), a.textPrimary)
                                : a.textPrimary,
                          ),
                          onPressed: () => setState(
                            () => p = p.copyWith(avatar: i, photo: null),
                          ),
                          icon: Icon(avatars[i]),
                        ),
                    ],
                  ),
                  TextFormField(
                    initialValue: p.name,
                    maxLength: 32,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Bitte gib einen Namen ein.'
                        : null,
                    onChanged: (v) => p = p.copyWith(name: v),
                  ),
                  TextFormField(
                    initialValue: p.nickname,
                    maxLength: 24,
                    decoration: const InputDecoration(labelText: 'Spitzname'),
                    onChanged: (v) => p = p.copyWith(nickname: v),
                  ),
                  ListTile(
                    title: const Text('Spielerfarbe'),
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor: Color(p.color),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final value = await showDialog<Color>(
                        context: context,
                        builder: (_) =>
                            ColorPicker('Spielerfarbe', Color(p.color)),
                      );
                      if (mounted && value != null) {
                        setState(() => p = p.copyWith(color: value.toARGB32()));
                      }
                    },
                  ),
                  ListTile(
                    title: const Text('Nationalität'),
                    leading: const Icon(Icons.flag_outlined),
                    trailing: Text(
                      p.country.isEmpty ? '–' : '${p.flag} ${p.country}',
                    ),
                    onTap: () async {
                      final v = await chooseCountry(context);
                      if (mounted && v != null) {
                        setState(() => p = p.copyWith(country: v));
                      }
                    },
                  ),
                  SwitchListTile(
                    title: const Text('Favorit'),
                    value: p.favorite,
                    onChanged: (v) =>
                        setState(() => p = p.copyWith(favorite: v)),
                  ),
                  if (busy) const LinearProgressIndicator(),
                  if (error != null) Text(error!),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: a.textPrimary),
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: busy ? null : save,
            child: const Text('Speichern'),
          ),
        ],
      ),
    );
  }
}

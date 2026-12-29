import 'package:darts_design_system/darts_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'supabase_controller_transport.dart';

class TvPairingPage extends ConsumerStatefulWidget {
  const TvPairingPage({super.key});

  @override
  ConsumerState<TvPairingPage> createState() => _TvPairingPageState();
}

class _TvPairingPageState extends ConsumerState<TvPairingPage> {
  final _code = TextEditingController();
  bool _saving = false;
  String? _message;
  bool _success = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _pair() async {
    if (_saving) return;
    final value = _code.text.trim().toUpperCase().replaceAll('-', '');
    if (!RegExp(r'^[0-9A-F]{8}$').hasMatch(value)) {
      setState(() {
        _success = false;
        _message = 'Bitte gib den 8-stelligen Code vom Fernseher ein.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      final transport = ref.read(controllerTransportProvider);
      if (transport == null) throw StateError('Cloud ist nicht konfiguriert');
      await transport.redeem(value);
      ref.invalidate(pairedDisplaySessionProvider);
      if (!mounted) return;
      setState(() {
        _success = true;
        _message =
            'Fernseher gekoppelt. Die Spielstände werden live übertragen.';
      });
      _code.clear();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _success = false;
        _message =
            'Code ungültig oder abgelaufen. Bitte neuen Code am TV anzeigen.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final arena = context.arena;
    final linked =
        ref.watch(pairedDisplaySessionProvider).asData?.value != null;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: GlassCard(
              inset: 28,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cast_connected_rounded,
                    size: 38,
                    color: arena.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    linked ? 'TV gekoppelt' : 'Fernseher koppeln',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: arena.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    linked
                        ? 'Der Fernseher zeigt freigegebene Spielstände und Treffer.'
                        : 'Öffne Dartex am Fernseher und gib den dort angezeigten Code ein.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: arena.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _code,
                    autofocus: true,
                    maxLength: 8,
                    textCapitalization: TextCapitalization.characters,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _pair(),
                    style: TextStyle(
                      color: arena.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 4,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Kopplungscode',
                      hintText: 'A1B2C3D4',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _saving ? null : _pair,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.link_rounded),
                    label: Text(_saving ? 'KOPPELT …' : 'FERNSEHER KOPPELN'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _success ? arena.success : arena.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

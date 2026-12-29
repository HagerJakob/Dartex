import 'dart:io';

import 'package:darts_models/player.dart';
import 'package:darts_storage/players.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Reopen, edit, favorite and delete by identity', () async {
    final dir = await Directory.systemTemp.createTemp('dartex_test');
    final file = File('${dir.path}/test.db');
    final db = PlayerDatabase(NativeDatabase(file));
    const p = Player(
      id: 'a',
      name: 'Alex',
      country: 'AT',
      nickname: 'Ace',
      color: 123,
    );
    await db.save(p);
    await db.save(p.copyWith(id: 'b', name: 'Zoe', favorite: true));
    await db.close();
    final reopened = PlayerDatabase(NativeDatabase(file));
    try {
      final players = await reopened.list();
      expect(players.first.id, 'b');
      expect(players.last, p);
      expect(p.flag, '🇦🇹');
      await reopened.save(p.copyWith(name: 'Sam'));
      await reopened.remove('b');
      expect((await reopened.list()).single.name, 'Sam');
      await expectLater(
        reopened.save(p.copyWith(name: ' ')),
        throwsArgumentError,
      );
    } finally {
      await reopened.close();
      await dir.delete(recursive: true);
    }
  });
}

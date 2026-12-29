import 'package:freezed_annotation/freezed_annotation.dart';

part 'player.freezed.dart';
part 'player.g.dart';

/// Stable identity for later statistics, independent of display names.
@freezed
abstract class Player with _$Player {
  const Player._();
  const factory Player({
    required String id,
    required String name,
    required int color,
    @Default('') String nickname,
    @Default('') String country,
    @Default(0) int avatar,
    String? photo,
    @Default(false) bool favorite,
    @Default(1) int version,
  }) = _Player;
  factory Player.fromJson(Map<String, dynamic> json) => _$PlayerFromJson(json);
  String get flag => country.length == 2
      ? String.fromCharCodes(country.codeUnits.map((v) => v + 127397))
      : '';
}

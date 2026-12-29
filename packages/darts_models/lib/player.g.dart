// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Player _$PlayerFromJson(Map<String, dynamic> json) => _Player(
  id: json['id'] as String,
  name: json['name'] as String,
  color: (json['color'] as num).toInt(),
  nickname: json['nickname'] as String? ?? '',
  country: json['country'] as String? ?? '',
  avatar: (json['avatar'] as num?)?.toInt() ?? 0,
  photo: json['photo'] as String?,
  favorite: json['favorite'] as bool? ?? false,
  version: (json['version'] as num?)?.toInt() ?? 1,
);

Map<String, dynamic> _$PlayerToJson(_Player instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'color': instance.color,
  'nickname': instance.nickname,
  'country': instance.country,
  'avatar': instance.avatar,
  'photo': instance.photo,
  'favorite': instance.favorite,
  'version': instance.version,
};

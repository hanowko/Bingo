import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/wallpaper_stub.dart'
    if (dart.library.io) '../../services/wallpaper_file.dart'
    as files;

@immutable
class ChatStyle {
  const ChatStyle({
    this.tint = 0,
    this.wall = 0,
    this.size = 15,
    this.radius = 20,
    this.pattern = true,
    this.shade = .25,
    this.photo,
  });
  static const tints = [
    0,
    0xff215fc4,
    0xff6a43c8,
    0xff00765b,
    0xffb52c65,
    0xffae4517,
    0xff33455f,
  ];
  static const walls = [
    [0, 0, 0],
    [0xffe6f4ff, 0xffbdcffa, 0xffe5deff],
    [0xffd9faf0, 0xffacd6c6, 0xffe7f2ce],
    [0xffffdfcd, 0xfff1bece, 0xfff8e6ec],
    [0xff292646, 0xff473377, 0xff14263f],
    [0xff102931, 0xff255057, 0xff111d2a],
  ];
  final int tint, wall;
  final double size, radius, shade;
  final bool pattern;
  final Uint8List? photo;

  ChatStyle copy({
    int? tint,
    int? wall,
    double? size,
    double? radius,
    bool? pattern,
    double? shade,
    Uint8List? photo,
  }) => ChatStyle(
    tint: tint ?? this.tint,
    wall: wall ?? this.wall,
    size: size ?? this.size,
    radius: radius ?? this.radius,
    pattern: pattern ?? this.pattern,
    shade: shade ?? this.shade,
    photo: wall != null ? null : photo ?? this.photo,
  );

  Color fill(ColorScheme c, bool outgoing) => !outgoing
      ? c.surface
      : tint == 0
      ? c.primary
      : Color(tints[tint]);
  Color ink(ColorScheme c, bool outgoing) => !outgoing
      ? c.onSurface
      : tint == 0
      ? c.onPrimary
      : Colors.white;

  BorderRadius shape(bool out, {bool start = true, bool end = true}) {
    final full = Radius.circular(radius);
    final top = start ? full : Radius.circular(radius * .3);
    final tail = Radius.circular(radius * (end ? .2 : .35));
    return BorderRadius.only(
      topLeft: out ? full : top,
      topRight: out ? top : full,
      bottomLeft: out ? full : tail,
      bottomRight: out ? tail : full,
    );
  }

  LinearGradient? get gradient => wall == 0
      ? null
      : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: walls[wall].map((v) => Color(v)).toList(),
        );

  static const _key = 'bingo.chat.style.v1';
  static final current = ValueNotifier(const ChatStyle());
  static int _slot = 0;

  static Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = jsonDecode(prefs.getString(_key) ?? '{}') as Map;
      int index(String name, int max) {
        final n = data[name];
        return n is int && n >= 0 && n < max ? n : 0;
      }

      double number(String name, double fallback, double min, double max) {
        final n = data[name];
        return n is num && n.isFinite ? n.toDouble().clamp(min, max) : fallback;
      }

      _slot = index('slot', 3);
      Uint8List? photo;
      if (_slot != 0) {
        try {
          photo = await files.readPhoto(_slot);
        } catch (_) {
          photo = null;
        }
      }
      current.value = ChatStyle(
        tint: index('tint', tints.length),
        wall: index('wall', walls.length),
        size: number('size', 15, 13, 22),
        radius: number('radius', 20, 4, 26),
        pattern: data['pattern'] != false,
        shade: number('shade', .25, 0, .8),
        photo: photo,
      );
    } catch (_) {
      current.value = const ChatStyle();
      _slot = 0;
    }
  }

  static Future<void> apply(ChatStyle style) async {
    final old = _slot;
    final photo = style.photo;
    final slot = photo == null
        ? 0
        : identical(photo, current.value.photo)
        ? old
        : old == 1
        ? 2
        : 1;
    try {
      if (photo != null && slot != old) await files.writePhoto(slot, photo);
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(
        _key,
        jsonEncode({
          'tint': style.tint,
          'wall': style.wall,
          'size': style.size,
          'radius': style.radius,
          'pattern': style.pattern,
          'shade': style.shade,
          'slot': slot,
        }),
      );
      if (!ok) throw StateError('Save failed');
    } catch (_) {
      if (slot != 0 && slot != old) await files.removePhoto(slot);
      rethrow;
    }
    current.value = style;
    _slot = slot;
    if (old != 0 && old != slot) await files.removePhoto(old);
  }

  static Future<void> clearPhoto() async {
    if (_slot == 0) return;
    final old = _slot;
    final plain = current.value.copy(wall: 0);
    current.value = plain;
    _slot = 0;
    await files.removePhoto(old);
    try {
      await apply(plain);
    } catch (_) {}
  }
}

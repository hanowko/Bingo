import '../core/theme/chat_style.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionStore {
  SessionStore._();
  static final avatar = ValueNotifier<String?>(null);

  static const String _nicknameKey = 'bingo_user_nickname';

  static final ValueNotifier<String?> nickname = ValueNotifier<String?>(null);

  static String? _nicknameFromToken(String token) {
    try {
      final parts = token.split('.');

      if (parts.length != 3) return null;

      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );

      if (payload is Map) {
        final value = (payload['username'] ?? payload['displayName'] ?? '')
            .toString()
            .trim();

        if (value.isNotEmpty) return value;
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  static Future<void> saveNickname(String value) async {
    final normalized = value.trim();

    if (normalized.isEmpty) return;

    final preferences = await SharedPreferences.getInstance();

    await preferences.setString(_nicknameKey, normalized);

    nickname.value = normalized;
  }

  static Future<void> saveFromAuthResponse(
    Map<String, dynamic> response,
    String token,
  ) async {
    String? name;

    final user = response['user'];
    avatar.value = user is Map
        ? (user['avatarUrl'] ?? user['avatar_url'])
        : null;

    if (user is Map) {
      name = (user['displayName'] ?? user['username'] ?? '').toString().trim();
    }

    name ??= _nicknameFromToken(token);

    if (name == null || name.isEmpty) {
      name = 'Пользователь';
    }

    await saveNickname(name);
  }

  static Future<void> restoreFromToken(String? token) async {
    if (token == null || token.isEmpty) {
      await clearNickname();
      return;
    }

    final preferences = await SharedPreferences.getInstance();

    final savedName = preferences.getString(_nicknameKey);

    if (savedName != null && savedName.trim().isNotEmpty) {
      nickname.value = savedName.trim();
      return;
    }

    final tokenName = _nicknameFromToken(token);

    await saveNickname(tokenName ?? 'Пользователь');
  }

  static Future<void> clearNickname() async {
    await ChatStyle.clearPhoto();
    final preferences = await SharedPreferences.getInstance();

    await preferences.remove(_nicknameKey);

    avatar.value = null;
    nickname.value = null;
  }
}

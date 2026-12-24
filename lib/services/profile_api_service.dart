import 'mobile_reads.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_service.dart';

/// API-операции профиля. Использует тот же сервер и JWT-токен,
/// что и основная авторизация Bingo.
class ProfileApiService {
  ProfileApiService._();

  static const Duration _timeout = Duration(seconds: 30);
  static final http.Client _client = http.Client();

  static Uri _uri(String path) {
    final base = ApiService.baseUrl.endsWith('/')
        ? ApiService.baseUrl.substring(0, ApiService.baseUrl.length - 1)
        : ApiService.baseUrl;

    return Uri.parse('$base$path');
  }

  static Future<String> _requireToken() async {
    final token = await ApiService.getToken();

    if (token == null || token.trim().isEmpty) {
      throw const ApiException('AUTH_REQUIRED');
    }

    return token;
  }

  static Map<String, dynamic> _decode(http.Response response) {
    if (response.body.isEmpty) {
      return <String, dynamic>{};
    }

    final dynamic decoded = jsonDecode(response.body);

    if (decoded is! Map) {
      throw const ApiException('INVALID_SERVER_RESPONSE');
    }

    return Map<String, dynamic>.from(decoded);
  }

  static Future<Map<String, dynamic>> _send({
    required String path,
    required String token,
    required String contentType,
    required Object body,
  }) async {
    try {
      final gen = MobileReads.generation;
      final response = await _client
          .put(
            _uri(path),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
              'Content-Type': contentType,
            },
            body: body,
          )
          .timeout(_timeout);

      if (gen != MobileReads.generation) {
        throw const ApiException('SESSION_CHANGED');
      }
      final data = _decode(response);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final code = response.statusCode == 413
            ? 'IMAGE_TOO_LARGE'
            : (data['error'] ?? 'HTTP_${response.statusCode}').toString();

        if (response.statusCode == 401 ||
            code == 'AUTH_REQUIRED' ||
            code == 'INVALID_OR_EXPIRED_TOKEN' ||
            code == 'SESSION_REVOKED') {
          await ApiService.clearToken();
        }

        throw ApiException(code);
      }

      return data;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('REQUEST_TIMEOUT');
    } on FormatException {
      throw const ApiException('INVALID_SERVER_RESPONSE');
    } on http.ClientException {
      throw const ApiException('NETWORK_ERROR');
    } catch (error) {
      if (error is ApiException) rethrow;
      throw const ApiException('NETWORK_ERROR');
    }
  }

  static Map<String, dynamic> _userFromResponse(Map<String, dynamic> response) {
    final dynamic rawUser = response['user'] ?? response;

    if (rawUser is! Map) {
      throw const ApiException('INVALID_SERVER_RESPONSE');
    }

    return Map<String, dynamic>.from(rawUser);
  }

  /// Возвращает профиль текущего пользователя.
  static Future<Map<String, dynamic>> getCurrentProfile({
    void Function(Map<String, dynamic>)? cached,
  }) async {
    final response = await ApiService.getCurrentUser(
      cached: cached == null ? null : (data) => cached(_userFromResponse(data)),
    );
    return _userFromResponse(response);
  }

  /// Сохраняет отображаемое имя, никнейм и описание.
  static Future<Map<String, dynamic>> updateProfile({
    required String username,
    required String displayName,
    required String bio,
  }) async {
    final token = await _requireToken();
    final response = await _send(
      path: '/api/users/me',
      token: token,
      contentType: 'application/json; charset=utf-8',
      body: jsonEncode({
        'username': username.trim().replaceFirst(RegExp(r'^@'), ''),
        'displayName': displayName.trim(),
        'bio': bio.trim(),
      }),
    );

    return _userFromResponse(response);
  }

  /// Загружает изображение как бинарное тело PUT-запроса.
  /// Сервер проверяет сигнатуру файла и его размер, а не доверяет расширению.
  static Future<Map<String, dynamic>> uploadImage({
    required String kind,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (kind != 'avatar' && kind != 'cover') {
      throw const ApiException('INVALID_IMAGE_KIND');
    }

    if (bytes.isEmpty) {
      throw const ApiException('INVALID_IMAGE');
    }

    if (!const {'image/jpeg', 'image/png', 'image/webp'}.contains(mimeType)) {
      throw const ApiException('UNSUPPORTED_IMAGE_TYPE');
    }

    final token = await _requireToken();
    final response = await _send(
      path: '/api/users/me/images/$kind',
      token: token,
      contentType: mimeType,
      body: bytes,
    );

    return _userFromResponse(response);
  }

  /// Request a bounded thumbnail only from our media host.
  static String preview(String url, int width) {
    final uri = Uri.parse(url);
    if (uri.scheme != 'https' ||
        !uri.hasAuthority ||
        uri.origin != Uri.parse(ApiService.baseUrl).origin ||
        !uri.path.startsWith('/uploads/')) {
      return url;
    }
    return uri
        .replace(
          queryParameters: {...uri.queryParameters, 'w': width.toString()},
        )
        .toString();
  }

  static String? resolveMediaUrl(dynamic value) {
    if (value is! String || value.trim().isEmpty) return null;

    final raw = value.trim();
    final parsed = Uri.tryParse(raw);

    if (parsed == null || parsed.userInfo.isNotEmpty || raw.contains(r'\')) {
      return null;
    }
    final base = Uri.parse(ApiService.baseUrl);
    if (parsed.hasScheme) {
      if (parsed.scheme == 'https' && parsed.host.isNotEmpty) {
        return parsed.toString();
      }
      if (parsed.scheme == 'http' &&
          parsed.host == base.host &&
          parsed.port == base.port) {
        return parsed.replace(scheme: 'https').toString();
      }
      return null;
    }
    if (parsed.hasAuthority) return null;
    final path = raw.startsWith('/') ? raw : '/$raw';
    return '${ApiService.baseUrl}$path';
  }
}

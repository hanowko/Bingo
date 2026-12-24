import 'mobile_reads.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'session_store.dart';

class ApiException implements Exception {
  final String code;

  const ApiException(this.code);

  @override
  String toString() => code;
}

class ApiService {
  ApiService._();

  static const _configured = String.fromEnvironment('BINGO_API_URL');
  static final String baseUrl = secureOrigin(
    _configured.isNotEmpty
        ? _configured
        : kIsWeb && Uri.base.scheme == 'https'
        ? Uri.base.origin
        : 'https://d2.linterna.cloud:4053',
  );

  static String secureOrigin(String value) {
    final uri = Uri.parse(value);
    if (uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw ArgumentError('BINGO_API_URL must be an HTTPS URL');
    }
    return uri.toString().replaceFirst(RegExp(r'/+$'), '');
  }

  static const String _tokenKey = 'bingo_auth_token';
  static const Duration _timeout = Duration(seconds: 20);

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  static final http.Client _client = http.Client();

  static Uri _uri(String path) {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;

    return Uri.parse('$normalizedBase$path');
  }

  static Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.body.isEmpty) {
      return <String, dynamic>{};
    }

    final dynamic decoded = jsonDecode(response.body);

    if (decoded is! Map) {
      throw const ApiException('INVALID_SERVER_RESPONSE');
    }

    return Map<String, dynamic>.from(decoded);
  }

  static String _serverError(Map<String, dynamic> data, int statusCode) {
    return (data['error'] ?? 'HTTP_$statusCode').toString();
  }

  static bool _isAuthenticationError(String code) {
    return code == 'AUTH_REQUIRED' ||
        code == 'INVALID_OR_EXPIRED_TOKEN' ||
        code == 'SESSION_REVOKED';
  }

  static Future<void> _clearTokenAfterRevocation() async {
    try {
      await clearToken();
    } catch (_) {
      // Ошибка очистки локального хранилища не должна
      // подменять исходную ошибку авторизации сервера.
    }
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _client
          .post(
            _uri(path),
            headers: const {
              'Content-Type': 'application/json; charset=utf-8',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      final data = _decodeResponse(response);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final code = _serverError(data, response.statusCode);

        if (_isAuthenticationError(code)) {
          await _clearTokenAfterRevocation();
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
    } catch (_) {
      throw const ApiException('NETWORK_ERROR');
    }
  }

  static Future<Map<String, dynamic>> _get(
    String path, {
    required String token,
  }) async {
    try {
      final gen = MobileReads.generation;
      final response = await MobileReads.get(_client, _uri(path), {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      }, _timeout);
      if (gen != MobileReads.generation) {
        throw const ApiException('SESSION_CHANGED');
      }
      final data = _decodeResponse(response);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final code = _serverError(data, response.statusCode);

        if (_isAuthenticationError(code)) {
          await _clearTokenAfterRevocation();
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
    } catch (_) {
      throw const ApiException('NETWORK_ERROR');
    }
  }

  /// Нормализация контакта:
  /// - email приводится к нижнему регистру;
  /// - международный телефон очищается от пробелов и скобок;
  /// - никнейм остаётся никнеймом.
  ///
  /// Нельзя автоматически добавлять + к любой строке,
  /// начинающейся с цифры 7: никнейм "7ivan" не телефон.
  static String _normalizeContact(String value) {
    final trimmed = value.trim();

    if (trimmed.contains('@')) {
      return trimmed.toLowerCase();
    }

    if (trimmed.startsWith('+')) {
      return trimmed.replaceAll(RegExp(r'[\s()-]'), '');
    }

    return trimmed;
  }

  static Future<void> _saveToken(Map<String, dynamic> response) async {
    final dynamic rawToken = response['token'];

    if (rawToken is! String || rawToken.trim().isEmpty) {
      throw const ApiException('TOKEN_NOT_RECEIVED');
    }

    final token = rawToken.trim();
    MobileReads.reset();

    try {
      await _secureStorage.write(key: _tokenKey, value: token);
    } catch (_) {
      throw const ApiException('SECURE_STORAGE_UNAVAILABLE');
    }

    // Удаляем ранее использовавшуюся копию токена из
    // SharedPreferences после успешной записи в secure storage.
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_tokenKey);
    } catch (_) {
      // Защищённая копия уже записана.
    }

    await SessionStore.saveFromAuthResponse(response, token);
  }

  /// Получает токен из защищённого хранилища.
  ///
  /// При первом запуске после обновления пытается перенести
  /// токен из старого SharedPreferences.
  static Future<String?> getToken() async {
    String? token;

    try {
      token = await _secureStorage.read(key: _tokenKey);
    } catch (_) {
      throw const ApiException('SECURE_STORAGE_UNAVAILABLE');
    }

    if (token != null && token.isNotEmpty) {
      return token;
    }

    // Миграция старой версии приложения.
    try {
      final preferences = await SharedPreferences.getInstance();
      final legacyToken = preferences.getString(_tokenKey);

      if (legacyToken == null || legacyToken.isEmpty) {
        return null;
      }

      try {
        await _secureStorage.write(key: _tokenKey, value: legacyToken);
      } catch (_) {
        throw const ApiException('SECURE_STORAGE_UNAVAILABLE');
      }

      await preferences.remove(_tokenKey);

      return legacyToken;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('SECURE_STORAGE_UNAVAILABLE');
    }
  }

  /// Удаляет токен и локальные данные пользователя.
  static Future<void> clearToken() async {
    MobileReads.reset();
    await TabSnapshots.clear();
    Object? storageError;

    try {
      await _secureStorage.delete(key: _tokenKey);
    } catch (error) {
      storageError = error;
    }

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_tokenKey);
    } catch (error) {
      storageError ??= error;
    }

    try {
      await SessionStore.clearNickname();
    } catch (error) {
      storageError ??= error;
    }

    if (storageError != null) {
      throw const ApiException('SECURE_STORAGE_UNAVAILABLE');
    }
  }

  /// Начало регистрации.
  static Future<void> startRegistration({
    required String nickname,
    required String contact,
  }) async {
    await _post('/api/auth/register/start', {
      'nickname': nickname.trim().toLowerCase(),
      'contact': _normalizeContact(contact),
    });
  }

  /// Проверка кода регистрации.
  static Future<String> verifyRegistration({
    required String nickname,
    required String contact,
    required String code,
  }) async {
    final response = await _post('/api/auth/register/verify', {
      'nickname': nickname.trim().toLowerCase(),
      'contact': _normalizeContact(contact),
      'code': code.trim(),
    });

    final dynamic token = response['verificationToken'];

    if (token is! String || token.isEmpty) {
      throw const ApiException('TOKEN_NOT_RECEIVED');
    }

    return token;
  }

  /// Завершение регистрации и сохранение JWT.
  static Future<void> completeRegistration({
    required String verificationToken,
    required String password,
  }) async {
    final response = await _post('/api/auth/register/complete', {
      'verificationToken': verificationToken,
      'password': password,
    });

    await _saveToken(response);
  }

  /// Вход по никнейму, email или международному телефону.
  static Future<void> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _post('/api/auth/login', {
      'identifier': _normalizeContact(identifier),
      'password': password,
    });

    await _saveToken(response);
  }

  static Future<void> startLogin({required String identifier}) async {
    await _post('/api/auth/login/telegram/start', {
      'contact': _normalizeContact(identifier),
    });
  }

  static Future<void> verifyLogin({
    required String identifier,
    required String code,
  }) async {
    final response = await _post('/api/auth/login/telegram/verify', {
      'contact': _normalizeContact(identifier),
      'code': code.trim(),
    });
    await _saveToken(response);
  }

  /// Начало восстановления пароля.
  static Future<void> startPasswordReset({required String contact}) async {
    await _post('/api/auth/password/reset/start', {
      'contact': _normalizeContact(contact),
    });
  }

  /// Проверка кода восстановления.
  static Future<String> verifyPasswordReset({
    required String contact,
    required String code,
  }) async {
    final response = await _post('/api/auth/password/reset/verify', {
      'contact': _normalizeContact(contact),
      'code': code.trim(),
    });

    final dynamic token = response['verificationToken'];

    if (token is! String || token.isEmpty) {
      throw const ApiException('TOKEN_NOT_RECEIVED');
    }

    return token;
  }

  /// Установка нового пароля.
  static Future<void> completePasswordReset({
    required String verificationToken,
    required String password,
  }) async {
    await _post('/api/auth/password/reset/complete', {
      'verificationToken': verificationToken,
      'password': password,
    });
  }

  /// Получение данных текущего пользователя.
  static Future<Map<String, dynamic>> getCurrentUser({
    void Function(Map<String, dynamic>)? cached,
  }) async {
    final gen = MobileReads.generation;
    final token = await getToken();

    if (token == null || token.isEmpty) {
      throw const ApiException('AUTH_REQUIRED');
    }

    if (cached != null) {
      await TabSnapshots.show('profile', token, gen, cached);
    }
    if (gen != MobileReads.generation) {
      throw const ApiException('SESSION_CHANGED');
    }
    final data = await _get('/api/users/me', token: token);
    if (data['user'] is Map) TabSnapshots.save('profile', token, gen, data);
    return data;
  }

  /// Перевод кодов backend в сообщения приложения.
  static String errorMessage(ApiException error, {required bool english}) {
    final en = english;

    switch (error.code) {
      case 'INVALID_NICKNAME':
        return en
            ? 'Nickname must be 3–32 characters: Latin letters, numbers or _.'
            : 'Никнейм должен содержать 3–32 символа: латиница, цифры и _.';

      case 'INVALID_CONTACT':
        return en
            ? 'Enter a valid email or phone in international format, starting with +.'
            : 'Введите корректную почту или телефон в международном формате, начиная с +.';

      case 'ACCOUNT_ALREADY_EXISTS':
      case 'USERNAME_TAKEN':
        return en
            ? 'An account with this nickname or contact already exists.'
            : 'Аккаунт с таким никнеймом или контактом уже существует.';

      case 'CODE_RATE_LIMIT':
        return en
            ? 'Too many codes requested. Try again later.'
            : 'Слишком часто запрашивается код. Попробуйте позже.';

      case 'LOGIN_RATE_LIMIT':
      case 'RATE_LIMITED':
        return en
            ? 'Too many requests. Try again later.'
            : 'Слишком много запросов. Попробуйте позже.';

      case 'EMAIL_DELIVERY_NOT_CONFIGURED':
        return en
            ? 'Email delivery is not configured on the server.'
            : 'На сервере не настроена отправка электронной почты.';

      case 'TELEGRAM_ACCOUNT_NOT_LINKED':
        return en
            ? 'Open @BingoAuthBot, share this phone number and try again.'
            : 'Откройте @BingoAuthBot, поделитесь этим номером и повторите запрос.';
      case 'TELEGRAM_DELIVERY_NOT_CONFIGURED':
      case 'TELEGRAM_DELIVERY_FAILED':
        return en
            ? 'Could not deliver the code via Telegram. Try again later.'
            : 'Не удалось отправить код в Telegram. Повторите позже.';

      case 'EMAIL_DELIVERY_FAILED':
        return en
            ? 'The email provider could not deliver the code.'
            : 'Почтовый сервис не смог отправить код.';

      case 'INVALID_VERIFICATION_DATA':
      case 'INVALID_CODE':
        return en
            ? 'The confirmation code is incorrect.'
            : 'Неверный код подтверждения.';

      case 'CODE_NOT_FOUND_OR_EXPIRED':
      case 'CODE_EXPIRED':
      case 'VERIFICATION_EXPIRED':
        return en
            ? 'The code has expired. Request a new one.'
            : 'Срок действия кода истёк. Запросите новый код.';

      case 'TOO_MANY_CODE_ATTEMPTS':
        return en
            ? 'Too many attempts. Request a new code.'
            : 'Слишком много попыток. Запросите новый код.';

      case 'ACCOUNT_NOT_FOUND':
        return en
            ? 'No account is registered with this contact.'
            : 'С этим контактом не найден аккаунт.';

      case 'PASSWORD_RULE':
      case 'PASSWORD_TOO_SHORT':
        return en
            ? 'Password must contain 8–128 characters.'
            : 'Пароль должен содержать от 8 до 128 символов.';

      case 'INVALID_CREDENTIALS':
        return en
            ? 'Incorrect nickname, email, phone or password.'
            : 'Неверный никнейм, почта, телефон или пароль.';

      case 'MISSING_CREDENTIALS':
        return en
            ? 'Enter your login and password.'
            : 'Введите логин и пароль.';

      case 'AUTH_REQUIRED':
      case 'INVALID_OR_EXPIRED_TOKEN':
      case 'SESSION_REVOKED':
        return en
            ? 'Your session has expired. Sign in again.'
            : 'Сессия истекла. Войдите в аккаунт снова.';

      case 'AUTH_CHECK_UNAVAILABLE':
        return en
            ? 'The server cannot verify your session right now. Try again.'
            : 'Сервер пока не может проверить сессию. Попробуйте позже.';

      case 'SECURE_STORAGE_UNAVAILABLE':
        return en
            ? 'Secure storage is unavailable. Check your device and browser security settings.'
            : 'Защищённое хранилище недоступно. Проверьте настройки безопасности устройства или браузера.';

      case 'INVALID_USER_ID':
        return en
            ? 'The selected user is invalid.'
            : 'Выбран некорректный пользователь.';

      case 'INVALID_CONVERSATION_ID':
        return en
            ? 'The conversation does not exist.'
            : 'Такой диалог не существует.';

      case 'INVALID_MESSAGE_CURSOR':
        return en
            ? 'Invalid message history cursor.'
            : 'Некорректный параметр загрузки истории сообщений.';

      case 'NOT_A_MEMBER':
        return en
            ? 'You are not a member of this conversation.'
            : 'Вы не являетесь участником этого диалога.';

      case 'MESSAGE_LENGTH':
        return en
            ? 'Message must contain between 1 and 5000 characters.'
            : 'Сообщение должно содержать от 1 до 5000 символов.';

      case 'SEARCH_QUERY_TOO_LONG':
        return en
            ? 'Search query is too long.'
            : 'Слишком длинный поисковый запрос.';

      case 'HTTP_403':
        return en ? 'Access denied.' : 'Нет доступа к этому разделу.';
      case 'HTTP_502':
      case 'HTTP_503':
      case 'HTTP_504':
        return en
            ? 'Server temporarily unavailable.'
            : 'Сервер временно недоступен.';
      case 'REQUEST_TIMEOUT':
        return en
            ? 'The server took too long to respond. Try again.'
            : 'Сервер слишком долго отвечает. Попробуйте ещё раз.';

      case 'NETWORK_ERROR':
        return en
            ? 'Could not connect to the server. Check your connection.'
            : 'Не удалось подключиться к серверу. Проверьте соединение.';

      case 'INVALID_SERVER_RESPONSE':
      case 'TOKEN_NOT_RECEIVED':
        return en
            ? 'The server returned an unexpected response.'
            : 'Сервер вернул неожиданный ответ.';

      default:
        return en
            ? 'Request failed. Server code: ${error.code}'
            : 'Не удалось выполнить запрос. Код сервера: ${error.code}';
    }
  }
}

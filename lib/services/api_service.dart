
import 'dart:async';
import 'dart:convert';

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

  static const String baseUrl = 'http://d2.linterna.cloud:4053';

  static const String _tokenKey = 'bingo_auth_token';
  static const Duration _timeout = Duration(seconds: 20);

  static final http.Client _client = http.Client();

  static Uri _uri(String path) {
    return Uri.parse('$baseUrl$path');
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

      final dynamic decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);

      if (decoded is! Map) {
        throw const ApiException('INVALID_SERVER_RESPONSE');
      }

      final data = Map<String, dynamic>.from(decoded);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw ApiException(
          (data['error'] ?? 'HTTP_${response.statusCode}').toString(),
        );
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
      final response = await _client
          .get(
            _uri(path),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);

      final dynamic decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);

      if (decoded is! Map) {
        throw const ApiException('INVALID_SERVER_RESPONSE');
      }

      final data = Map<String, dynamic>.from(decoded);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw ApiException(
          (data['error'] ?? 'HTTP_${response.statusCode}').toString(),
        );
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

  static String _normalizeContact(String value) {
    final trimmed = value.trim();

    if (trimmed.contains('@')) {
      return trimmed.toLowerCase();
    }

    var phone = trimmed.replaceAll(RegExp(r'[\s()-]'), '');

    // Российский номер без плюса:
    // 79991234567 -> +79991234567.
    if (phone.startsWith('7')) {
      phone = '+$phone';
    }

    return phone;
  }

  // Сохранение токена и ника после успешного входа
  // или завершения регистрации.
  static Future<void> _saveToken(
    Map<String, dynamic> response,
  ) async {
    final token = response['token'];

    if (token is! String || token.isEmpty) {
      throw const ApiException('TOKEN_NOT_RECEIVED');
    }

    final preferences = await SharedPreferences.getInstance();

    await preferences.setString(_tokenKey, token);

    await SessionStore.saveFromAuthResponse(
      response,
      token,
    );
  }

  static Future<String?> getToken() async {
    final preferences = await SharedPreferences.getInstance();

    return preferences.getString(_tokenKey);
  }

  // Полный выход: удаляем токен и сохранённый ник.
  static Future<void> clearToken() async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.remove(_tokenKey);

    await SessionStore.clearNickname();
  }

  // Начало регистрации.
  // Сервер отправляет код на email или телефон.
  static Future<void> startRegistration({
    required String nickname,
    required String contact,
  }) async {
    await _post(
      '/api/auth/register/start',
      {
        'nickname': nickname.trim().toLowerCase(),
        'contact': _normalizeContact(contact),
      },
    );
  }

  // Проверка кода регистрации.
  // Сервер возвращает временный verificationToken.
  static Future<String> verifyRegistration({
    required String nickname,
    required String contact,
    required String code,
  }) async {
    final response = await _post(
      '/api/auth/register/verify',
      {
        'nickname': nickname.trim().toLowerCase(),
        'contact': _normalizeContact(contact),
        'code': code.trim(),
      },
    );

    final token = response['verificationToken'];

    if (token is! String || token.isEmpty) {
      throw const ApiException('TOKEN_NOT_RECEIVED');
    }

    return token;
  }

  // Создание аккаунта после подтверждения контакта.
  static Future<void> completeRegistration({
    required String verificationToken,
    required String password,
  }) async {
    final response = await _post(
      '/api/auth/register/complete',
      {
        'verificationToken': verificationToken,
        'password': password,
      },
    );

    await _saveToken(response);
  }

  // Вход по логину, почте или телефону и паролю.
  static Future<void> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _post(
      '/api/auth/login',
      {
        'identifier': _normalizeContact(identifier),
        'password': password,
      },
    );

    await _saveToken(response);
  }

  // Первый этап входа: проверка пароля и отправка кода.
  static Future<void> startLogin({
    required String identifier,
    required String password,
  }) async {
    await _post(
      '/api/auth/login/start',
      {
        'identifier': _normalizeContact(identifier),
        'password': password,
      },
    );
  }

  // Второй этап входа: проверка кода и сохранение токена.
  static Future<void> verifyLogin({
    required String identifier,
    required String code,
  }) async {
    final response = await _post(
      '/api/auth/login/verify',
      {
        'identifier': _normalizeContact(identifier),
        'code': code.trim(),
      },
    );

    await _saveToken(response);
  }

  // Запрос кода для сброса пароля.
  static Future<void> startPasswordReset({
    required String contact,
  }) async {
    await _post(
      '/api/auth/password/reset/start',
      {
        'contact': _normalizeContact(contact),
      },
    );
  }

  // Проверка кода сброса пароля.
  static Future<String> verifyPasswordReset({
    required String contact,
    required String code,
  }) async {
    final response = await _post(
      '/api/auth/password/reset/verify',
      {
        'contact': _normalizeContact(contact),
        'code': code.trim(),
      },
    );

    final token = response['verificationToken'];

    if (token is! String || token.isEmpty) {
      throw const ApiException('TOKEN_NOT_RECEIVED');
    }

    return token;
  }

  // Установка нового пароля.
  static Future<void> completePasswordReset({
    required String verificationToken,
    required String password,
  }) async {
    await _post(
      '/api/auth/password/reset/complete',
      {
        'verificationToken': verificationToken,
        'password': password,
      },
    );
  }

  // Получение профиля текущего пользователя.
  static Future<Map<String, dynamic>> getCurrentUser() async {
    final token = await getToken();

    if (token == null || token.isEmpty) {
      throw const ApiException('AUTH_REQUIRED');
    }

    return _get(
      '/api/users/me',
      token: token,
    );
  }

  // Перевод ошибок сервера на язык приложения.
  static String errorMessage(
    ApiException error, {
    required bool english,
  }) {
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

      case 'EMAIL_DELIVERY_NOT_CONFIGURED':
        return en
            ? 'Email delivery is not configured on the server.'
            : 'На сервере не настроена отправка электронной почты.';

      case 'SMS_DELIVERY_NOT_CONFIGURED':
        return en
            ? 'SMS delivery is not configured on the server.'
            : 'На сервере не настроена отправка SMS.';

      case 'EMAIL_DELIVERY_FAILED':
        return en
            ? 'The email provider could not deliver the code.'
            : 'Почтовый сервис не смог отправить код.';

      case 'SMS_DELIVERY_FAILED':
        return en
            ? 'The SMS provider could not deliver the code.'
            : 'SMS-сервис не смог отправить код.';

      case 'TELEGRAM_BRIDGE_NOT_CONFIGURED':
        return en
            ? 'Telegram delivery is not configured on the server.'
            : 'На сервере не настроена отправка кодов через Telegram.';

      case 'TELEGRAM_BRIDGE_SECRET_REJECTED':
        return en
            ? 'Telegram bridge authentication failed. Check the shared secret.'
            : 'Telegram-мост отклонил секретный ключ. Проверьте, что на обоих серверах указан один и тот же ключ.';

      case 'TELEGRAM_USER_NOT_LINKED':
        return en
            ? 'Open @BingoAuthBot, press Start and share your phone number first.'
            : 'Сначала откройте @BingoAuthBot, нажмите Start и поделитесь номером телефона.';

      case 'TELEGRAM_BRIDGE_UNAVAILABLE':
      case 'TELEGRAM_BRIDGE_DELIVERY_FAILED':
        return en
            ? 'Could not send the Telegram code. Try again later.'
            : 'Не удалось отправить код через Telegram. Попробуйте позже.';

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
            ? 'Password must contain at least 8 characters.'
            : 'Пароль должен содержать минимум 8 символов.';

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
        return en
            ? 'Your session has expired. Sign in again.'
            : 'Сессия истекла. Войдите в аккаунт снова.';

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

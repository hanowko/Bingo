import 'mobile_reads.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, ValueNotifier;
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'api_service.dart';

class ChatUser {
  final int id;
  final String username;
  final String displayName;
  final String? avatarUrl;

  const ChatUser({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: _toInt(json['id']),
      username: (json['username'] ?? '').toString(),
      displayName: (json['displayName'] ?? json['username'] ?? '').toString(),
      avatarUrl: json['avatarUrl']?.toString(),
    );
  }
}

class ChatConversation {
  final int id;
  final int? peerUserId;
  final String peerUsername;
  final String peerDisplayName;
  final String? peerAvatarUrl;
  final int lastId;
  final int unreadCount;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final DateTime? createdAt;

  const ChatConversation({
    required this.id,
    required this.peerUserId,
    required this.peerUsername,
    required this.peerDisplayName,
    this.peerAvatarUrl,
    this.lastId = 0,
    this.unreadCount = 0,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.createdAt,
  });

  ChatConversation withMessage(ChatMessage message, int myId) {
    if (id != message.conversationId || lastId >= message.id) return this;
    return ChatConversation(
      id: id,
      peerUserId: peerUserId,
      peerUsername: peerUsername,
      peerDisplayName: peerDisplayName,
      peerAvatarUrl: peerAvatarUrl,
      createdAt: createdAt,
      lastId: message.id,
      lastMessage: message.body,
      lastMessageAt: message.createdAt,
      unreadCount: unreadCount + (message.senderId == myId ? 0 : 1),
    );
  }

  // A socket event may arrive after the server took its HTTP snapshot.
  static List<ChatConversation> mergeSnapshot(
    List<ChatConversation> local,
    List<ChatConversation> snapshot,
  ) {
    final byId = {for (final chat in snapshot) chat.id: chat};
    final newer = [
      for (final chat in local)
        if (chat.lastId > (byId[chat.id]?.lastId ?? chat.lastId)) chat,
    ];
    for (final chat in newer) {
      byId.remove(chat.id);
    }
    return [...newer, ...byId.values];
  }

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    final rawId = json['conversationId'] ?? json['id'];

    return ChatConversation(
      id: _toInt(rawId),
      peerUserId: json['peerUserId'] == null
          ? null
          : _toInt(json['peerUserId']),
      peerUsername: (json['peerUsername'] ?? '').toString(),
      peerDisplayName: (json['peerDisplayName'] ?? json['peerUsername'] ?? '')
          .toString(),
      peerAvatarUrl: json['peerAvatarUrl']?.toString(),
      lastId: _toInt(json['lastId']),
      unreadCount: _toInt(json['unreadCount']),
      lastMessage: (json['lastMessage'] ?? '').toString(),
      lastMessageAt: _toDateTime(json['lastMessageAt']),
      createdAt: _toDateTime(json['createdAt']),
    );
  }
}

class ChatMessage {
  final int id;
  final int conversationId;
  final int senderId;
  final String? quote;
  final String senderUsername;
  final String senderDisplayName;
  final String body;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    this.quote,
    required this.senderId,
    required this.senderUsername,
    required this.senderDisplayName,
    required this.body,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: _toInt(json['id']),
      conversationId: _toInt(json['conversationId']),
      quote: json['quote'] as String?,
      senderId: _toInt(json['senderId']),
      senderUsername: (json['senderUsername'] ?? '').toString(),
      senderDisplayName:
          (json['senderDisplayName'] ?? json['senderUsername'] ?? '')
              .toString(),
      body: (json['body'] ?? '').toString(),
      createdAt: _toDateTime(json['createdAt']) ?? DateTime.now(),
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _toDateTime(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

class ChatApiService {
  ChatApiService._();

  static final http.Client _client = http.Client();

  static const Duration _timeout = Duration(seconds: 20);

  static Future<String> _requireToken() async {
    final token = await ApiService.getToken();

    if (token == null || token.isEmpty) {
      throw const ApiException('AUTH_REQUIRED');
    }

    return token;
  }

  static Uri _uri(String path, {Map<String, String>? queryParameters}) {
    final baseUrl = ApiService.baseUrl.replaceFirst(RegExp(r'/+$'), '');

    final normalizedPath = path.startsWith('/') ? path : '/$path';

    return Uri.parse('$baseUrl$normalizedPath')
        .replace(queryParameters: queryParameters);
  }

  static Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParameters,
    String? snapshot,
    void Function(Map<String, dynamic>)? cached,
  }) async {
    final gen = MobileReads.generation;
    final token = await _requireToken();

    final uri = _uri(path, queryParameters: queryParameters);

    final headers = <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };

    try {
      late final http.Response response;

      if (method == 'GET') {
        if (snapshot != null && cached != null) {
          await TabSnapshots.show(snapshot, token, gen, cached);
        }
        if (gen != MobileReads.generation) {
          throw const ApiException('SESSION_CHANGED');
        }
        response = await MobileReads.get(_client, uri, headers, _timeout);
      } else {
        headers['Content-Type'] = 'application/json; charset=utf-8';

        final send = method == 'PUT' ? _client.put : _client.post;
        response = await send(
          uri,
          headers: headers,
          body: jsonEncode(body ?? const <String, dynamic>{}),
        ).timeout(_timeout);
      }

      if (gen != MobileReads.generation) {
        throw const ApiException('SESSION_CHANGED');
      }
      final dynamic decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);

      if (decoded is! Map) {
        throw const ApiException('INVALID_SERVER_RESPONSE');
      }

      final data = Map<String, dynamic>.from(decoded);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final code = (data['error'] ?? 'HTTP_${response.statusCode}')
            .toString();

        if (code == 'SESSION_REVOKED' ||
            code == 'INVALID_OR_EXPIRED_TOKEN' ||
            code == 'AUTH_REQUIRED') {
          await ApiService.clearToken();
        }

        throw ApiException(code);
      }

      if (method == 'GET' && snapshot != null) {
        TabSnapshots.save(snapshot, token, gen, data);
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

  // Поиск пользователей.
  static Future<List<ChatUser>> searchUsers(String query) async {
    final normalizedQuery = query.trim();

    if (normalizedQuery.isEmpty) return const [];

    if (normalizedQuery.length > 64) {
      throw const ApiException('SEARCH_QUERY_TOO_LONG');
    }

    final data = await request(
      'GET',
      '/api/users',
      queryParameters: {'q': normalizedQuery},
    );

    final users = data['users'];

    if (users is! List) return const [];

    return users
        .whereType<Map>()
        .map((item) => ChatUser.fromJson(Map<String, dynamic>.from(item)))
        .where((user) => user.id > 0)
        .toList();
  }

  // Загрузка публичного профиля другого пользователя.
  static Future<Map<String, dynamic>> getUserProfile(int userId) async {
    if (userId <= 0) {
      throw const ApiException('INVALID_USER_ID');
    }

    final data = await request('GET', '/api/users/$userId');

    final user = data['user'];

    if (user is! Map) {
      throw const ApiException('INVALID_SERVER_RESPONSE');
    }

    return Map<String, dynamic>.from(user);
  }

  // Получение списка чатов.
  static Future<List<ChatConversation>> getConversations() async {
    final data = await request('GET', '/api/conversations');

    return parseConversations(data);
  }

  static List<ChatConversation> parseConversations(Map<String, dynamic> data) {
    final conversations = data['conversations'];

    if (conversations is! List) {
      throw const ApiException('INVALID_SERVER_RESPONSE');
    }

    return conversations
        .whereType<Map>()
        .map(
          (item) => ChatConversation.fromJson(Map<String, dynamic>.from(item)),
        )
        .where((conversation) => conversation.id > 0)
        .toList();
  }

  // Создание диалога.
  static Future<int> createConversation(int userId) async {
    if (userId <= 0) {
      throw const ApiException('INVALID_USER_ID');
    }

    final data = await request(
      'POST',
      '/api/conversations',
      body: {'userId': userId},
    );

    final id = _toInt(data['conversationId']);

    if (id <= 0) {
      throw const ApiException('INVALID_SERVER_RESPONSE');
    }

    return id;
  }

  // Получение сообщений.
  static Future<({List<ChatMessage> items, int seen})> history(
    int conversationId, {
    int? before,
    int? after,
  }) async {
    if (conversationId <= 0 || (before != null && before <= 0)) {
      throw const ApiException('INVALID_MESSAGE_CURSOR');
    }

    final data = await request(
      'GET',
      '/api/conversations/$conversationId/messages',
      queryParameters: {
        if (before != null) 'before': '$before',
        if (after != null) 'after': '$after',
      },
    );
    final messages = data['messages'];
    if (messages is! List) throw const ApiException('INVALID_SERVER_RESPONSE');
    final items = messages
        .whereType<Map>()
        .map((item) => ChatMessage.fromJson(Map<String, dynamic>.from(item)))
        .where((message) => message.id > 0)
        .toList();
    return (items: items, seen: _toInt(data['seen']));
  }

  // Отправка сообщения.
  static Future<ChatMessage> sendMessage(
    int conversationId,
    String body, {
    String? clientKey,
    int? replyTo,
  }) async {
    final normalizedBody = body.trim();

    if (conversationId <= 0) {
      throw const ApiException('INVALID_CONVERSATION_ID');
    }

    if (normalizedBody.isEmpty || normalizedBody.length > 5000) {
      throw const ApiException('MESSAGE_LENGTH');
    }

    final data = await request(
      'POST',
      '/api/conversations/$conversationId/messages',
      body: {
        'body': normalizedBody,
        'clientKey': ?clientKey,
        'replyTo': ?replyTo,
      },
    );

    final message = data['message'];

    if (message is! Map) {
      throw const ApiException('INVALID_SERVER_RESPONSE');
    }

    return ChatMessage.fromJson(Map<String, dynamic>.from(message));
  }

  static final socialChanges = ValueNotifier<int>(0);
  static Future<io.Socket>? _shared;
  static Future<io.Socket> socket() => _shared ??= createSocket().then(
    (s) {
      s.connect();
      return s;
    },
    onError: (Object e) {
      _shared = null;
      throw e;
    },
  );
  static void reconnect() {
    final current = _shared;
    current?.then((socket) {
      if (identical(current, _shared) && !socket.connected) socket.connect();
    }, onError: (Object _) {});
  }

  static void closeSocket() {
    final previous = _shared;
    _shared = null;
    previous?.then((s) {
      s.dispose();
    }, onError: (Object _) {});
  }

  // Socket.IO.
  static Future<io.Socket> createSocket() async {
    final token = await _requireToken();

    final builder = io.OptionBuilder()
        .setAuth({'token': token})
        .setTimeout(20000)
        .enableReconnection()
        .setReconnectionDelay(1000)
        .setReconnectionDelayMax(15000)
        .enableForceNew()
        .disableAutoConnect();

    if (kIsWeb) {
      builder.setTransports(['polling', 'websocket']);
    } else {
      builder.setTransports(['websocket']);
    }

    return io.io(ApiService.baseUrl, builder.build());
  }
}

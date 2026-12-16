import 'dart:async';

import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/chat_api_service.dart';
import '../widgets/bingo_background_pattern.dart';
import '../widgets/user_avatar.dart';
import 'public_profile_screen.dart';

class ChatConversationScreen extends StatefulWidget {
  final ChatConversation conversation;
  final int currentUserId;
  final IO.Socket? socket;

  const ChatConversationScreen({
    super.key,
    required this.conversation,
    required this.currentUserId,
    required this.socket,
  });

  @override
  State<ChatConversationScreen> createState() =>
      _ChatConversationScreenState();
}

class _ChatConversationScreenState
    extends State<ChatConversationScreen> {
  late final TextEditingController _messageController;
  late final ScrollController _scrollController;

  late final void Function(dynamic) _connectListener;
  late final void Function(dynamic) _messageListener;

  List<ChatMessage> _messages = [];

  bool _loading = true;
  bool _sending = false;

  String? _error;

  AppLocalizations get _l10n =>
      AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark
          ? const Color(0xFF08080B)
          : const Color(0xFFF8F8FC);

  Color get _surface =>
      _isDark
          ? const Color(0xFF202024)
          : Colors.white;

  Color get _primaryText =>
      _isDark
          ? const Color(0xFFF5F5F7)
          : const Color(0xFF202027);

  Color get _secondaryText =>
      _isDark
          ? const Color(0xFF96969E)
          : const Color(0xFF777780);

  String get _title {
    final name = widget.conversation.peerDisplayName.trim();

    if (name.isNotEmpty) return name;

    return _t('chatsDialogFallback').replaceAll(
      '{id}',
      widget.conversation.id.toString(),
    );
  }

  @override
  void initState() {
    super.initState();

    _messageController = TextEditingController();
    _scrollController = ScrollController();

    _connectListener = (_) => _joinConversation();
    _messageListener = _handleSocketMessage;

    widget.socket?.onConnect(_connectListener);
    widget.socket?.on('message:new', _messageListener);

    _joinConversation();

    unawaited(_loadMessages());
  }

  @override
  void dispose() {
    widget.socket?.off('connect', _connectListener);
    widget.socket?.off('message:new', _messageListener);

    _messageController.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  void _joinConversation() {
    final socket = widget.socket;

    if (socket == null || !socket.connected) return;

    socket.emit('conversation:join', {
      'conversationId': widget.conversation.id,
    });
  }

  Future<void> _loadMessages() async {
    try {
      final loaded = await ChatApiService.getMessages(
        widget.conversation.id,
      );

      if (!mounted) return;

      final byId = <int, ChatMessage>{
        for (final message in _messages)
          message.id: message,
        for (final message in loaded)
          message.id: message,
      };

      final merged = byId.values.toList()
        ..sort((a, b) => a.id.compareTo(b.id));

      setState(() {
        _messages = merged;
        _loading = false;
        _error = null;
      });

      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _errorText(error);
      });
    }
  }

  String _errorText(Object error) {
    if (error is ApiException) {
      return ApiService.errorMessage(
        error,
        english: _l10n.locale.languageCode == 'en',
      );
    }

    return _t('commonUnexpectedError');
  }

  void _handleSocketMessage(dynamic data) {
    if (data is! Map) return;

    try {
      final message = ChatMessage.fromJson(
        Map<String, dynamic>.from(data),
      );

      if (message.conversationId !=
              widget.conversation.id ||
          message.id <= 0) {
        return;
      }

      _insertMessage(message);
    } catch (_) {
      // Некорректное realtime-сообщение пропускается.
    }
  }

  void _insertMessage(ChatMessage message) {
    if (!mounted ||
        _messages.any((item) => item.id == message.id)) {
      return;
    }

    setState(() {
      _messages = [..._messages, message]
        ..sort((a, b) => a.id.compareTo(b.id));
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();

    if (text.isEmpty || _sending) return;

    if (text.length > 5000) {
      _showNotice(_t('chatsMessageTooLong'));
      return;
    }

    setState(() {
      _sending = true;
    });

    try {
      final message = await ChatApiService.sendMessage(
        widget.conversation.id,
        text,
      );

      if (!mounted) return;

      _messageController.clear();

      _insertMessage(message);
    } catch (error) {
      if (mounted) {
        _showNotice(_errorText(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  void _openProfile() {
    final userId = widget.conversation.peerUserId;

    if (userId == null || userId <= 0) return;

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(
          userId: userId,
          fallbackName: _title,
          fallbackUsername:
              widget.conversation.peerUsername,
        ),
      ),
    );
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    return Scaffold(
      backgroundColor: _background,
      resizeToAvoidBottomInset: true,

      // Верхняя панель
      appBar: AppBar(
        backgroundColor: _isDark
            ? const Color(0xFF0D0D10)
            : Colors.white,
        foregroundColor: _primaryText,
        elevation: 0,
        titleSpacing: 0,

        title: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openProfile,
          child: Row(
            children: [
              UserAvatar(
                imageUrl:
                    widget.conversation.peerAvatarUrl,
                name: _title,
                size: responsive.s(42),
              ),

              SizedBox(width: responsive.s(10)),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: responsive.s(14),
                        fontWeight: FontWeight.w700,
                        color: _primaryText,
                      ),
                    ),

                    Text(
                      '@${widget.conversation.peerUsername}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: responsive.s(9),
                        color: _secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        actions: [
          IconButton(
            tooltip: _t('profileTitle'),
            onPressed: _openProfile,
            icon: const Icon(
              Icons.person_outline_rounded,
            ),
          ),
        ],
      ),

      // Основная часть
      body: Stack(
        children: [
          Positioned.fill(
            child: BingoBackgroundPattern(
              isDark: _isDark,
            ),
          ),

          Column(
            children: [
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : _error != null && _messages.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: _secondaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextButton(
                                    onPressed: _loadMessages,
                                    child: Text(
                                      _t('chatsRetry'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _messages.isEmpty
                            ? Center(
                                child: Text(
                                  _t('chatsStartConversation'),
                                  style: TextStyle(
                                    color: _secondaryText,
                                    fontFamily: 'Montserrat',
                                  ),
                                ),
                              )
                            : ListView.builder(
                                controller: _scrollController,
                                physics:
                                    const BouncingScrollPhysics(),
                                padding: EdgeInsets.all(
                                  responsive.s(13),
                                ),
                                itemCount: _messages.length,
                                itemBuilder: (context, index) {
                                  return _messageBubble(
                                    _messages[index],
                                  );
                                },
                              ),
              ),

              // Поле ввода сообщения
              _buildComposer(responsive),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComposer(Responsive responsive) {
    return Container(
      color: _isDark
          ? const Color(0xFF0D0D10)
          : Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            responsive.s(10),
            responsive.s(8),
            responsive.s(10),
            responsive.s(8),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization:
                      TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  style: TextStyle(
                    color: _primaryText,
                    fontSize: responsive.s(12),
                    fontFamily: 'Montserrat',
                  ),
                  decoration: InputDecoration(
                    hintText: _t('chatsMessageHint'),
                    filled: true,
                    fillColor: _surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 12,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),

              SizedBox(width: responsive.s(8)),

              Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF9656E8),
                      Color(0xFF6540B8),
                    ],
                  ),
                ),
                child: IconButton(
                  onPressed:
                      _sending ? null : _sendMessage,
                  icon: _sending
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Пузырь сообщения
  Widget _messageBubble(ChatMessage message) {
    final responsive = Responsive(context);

    final outgoing =
        message.senderId == widget.currentUserId;

    final bubbleColor = outgoing
        ? const Color(0xFF7650C9)
        : (_isDark
            ? const Color(0xFF202024)
            : Colors.white);

    return Align(
      alignment: outgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: responsive.s(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!outgoing) ...[
              UserAvatar(
                imageUrl:
                    widget.conversation.peerAvatarUrl,
                name: _title,
                size: responsive.s(28),
              ),
              SizedBox(width: responsive.s(6)),
            ],

            Flexible(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth:
                      MediaQuery.sizeOf(context).width *
                          0.75,
                ),
                padding: EdgeInsets.fromLTRB(
                  responsive.s(12),
                  responsive.s(9),
                  responsive.s(12),
                  responsive.s(6),
                ),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(
                      outgoing ? 16 : 4,
                    ),
                    bottomRight: Radius.circular(
                      outgoing ? 4 : 16,
                    ),
                  ),
                  border: outgoing
                      ? null
                      : Border.all(
                          color: _isDark
                              ? const Color(0xFF303036)
                              : const Color(0xFFE7E7EC),
                          width: 0.5,
                        ),
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.end,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        message.body,
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: Colors.white,
                          fontSize: responsive.s(12),
                          height: 1.4,
                        ),
                      ),
                    ),

                    SizedBox(height: responsive.s(4)),

                    Text(
                      TimeOfDay.fromDateTime(
                        message.createdAt,
                      ).format(context),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: outgoing
                            ? Colors.white.withValues(
                                alpha: 0.72,
                              )
                            : _secondaryText,
                        fontSize: responsive.s(8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
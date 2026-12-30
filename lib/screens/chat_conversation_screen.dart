import '../core/theme/chat_style.dart';
import 'chat_style_screen.dart';
import '../services/mobile_reads.dart';
import '../widgets/bingo_states.dart';
import '../widgets/message_search.dart';
import '../widgets/bingo_ui.dart';

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../core/theme/app_colors.dart';
import '../core/utils/responsive.dart';
import '../widgets/chat_header.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/chat_api_service.dart';
import '../services/chat_drafts.dart';
import '../widgets/chat_wall.dart';

import '../widgets/chat_controls.dart';
import '../widgets/conversation_tools.dart';
import 'public_profile_screen.dart';

class ChatConversationScreen extends StatefulWidget {
  final ChatConversation conversation;
  final int currentUserId;
  final io.Socket? socket;
  const ChatConversationScreen({
    super.key,
    required this.conversation,
    required this.currentUserId,
    required this.socket,
  });
  @override
  State<ChatConversationScreen> createState() => _ConversationState();
}

class _ConversationState extends State<ChatConversationScreen>
    with WidgetsBindingObserver {
  final _focus = FocusNode();
  final _arrivals = <int, DateTime>{};
  final _draft = TextEditingController();
  final _scroll = ScrollController();
  // Keep only recent previews in RAM for the current signed-in session.
  static final _recent = _sessionCache();
  static Map<(int, int, int), List<ChatMessage>> _sessionCache() {
    final entries = <(int, int, int), List<ChatMessage>>{};
    MobileReads.generationSignal.addListener(entries.clear);
    return entries;
  }

  late final _cacheKey = (
    MobileReads.generation,
    widget.currentUserId,
    chat.id,
  );
  final _items = <ChatMessage>[];
  void _remember() {
    if (_cacheKey.$1 != MobileReads.generation || _first) return;
    _recent.remove(_cacheKey);
    _recent[_cacheKey] = _items.take(30).toList();
    if (_recent.length > 10) _recent.remove(_recent.keys.first);
  }

  final _ids = <int>{};
  final _random = Random.secure();
  io.Socket? get socket => widget.socket;
  ChatConversation get chat => widget.conversation;
  String t(String key) => AppLocalizations.of(context).text(key);
  ColorScheme get colors => Theme.of(context).colorScheme;
  bool get dark => Theme.of(context).brightness == Brightness.dark;
  String get title =>
      chat.peerDisplayName.isEmpty ? chat.peerUsername : chat.peerDisplayName;
  bool _first = true,
      _busy = false,
      _more = true,
      _older = false,
      _again = false,
      _sending = false,
      _away = false;
  final _selected = <int>{};
  int _pendingCount = 0;
  int? _boundary;
  bool _showJump = false;
  void _toggleSelection(ChatMessage m) {
    _focus.unfocus();
    setState(() {
      if (!_selected.remove(m.id)) _selected.add(m.id);
    });
  }

  void _closeSelection() => setState(_selected.clear);
  Future<void> _copySelected() async {
    await Clipboard.setData(
      ClipboardData(text: selectedText(_items, _selected)),
    );
    if (mounted) {
      _closeSelection();
      _notice(t('copied'));
    }
  }

  int _seen = 0, _marked = 0, _cursor = 0;
  ChatMessage? _reply;
  String? _error, _failedKey, _failedBody;
  int? _failedReply;
  Timer? _timer, _saveTimer, _clearHighlight;
  int? _highlight;
  late final _drafts = ChatDrafts(widget.currentUserId, chat.id);
  bool _edited = false, _startedEditing = false;
  String _lastText = '';

  Future<void> _restoreDraft() async {
    final saved = await _drafts.read();
    if (!mounted ||
        _startedEditing ||
        saved == null ||
        saved['text'] is! String) {
      return;
    }
    final text = saved['text'] as String;
    setState(() {
      _lastText = text;
      _draft.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      if (saved['replyId'] is int) {
        _reply = ChatMessage.fromJson({
          'id': saved['replyId'],
          'conversationId': chat.id,
          'body': saved['quote'],
        });
      }
      _failedKey = saved['clientKey'] as String?;
      _failedBody = text.trim();
      _failedReply = _reply?.id;
    });
  }

  void _onText() {
    if (_draft.text == _lastText) return;
    _lastText = _draft.text;
    _changed();
  }

  void _changed() {
    _startedEditing = true;
    _edited = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), _flush);
  }

  void _flush() {
    _saveTimer?.cancel();
    if (!_edited) return;
    _edited = false;
    final retry =
        _failedBody == _draft.text.trim() && _failedReply == _reply?.id;
    unawaited(
      _drafts.save(
        _draft.text,
        clientKey: retry ? _failedKey : null,
        replyId: _reply?.id,
        quote: _reply?.body,
      ),
    );
  }

  bool get _bottom => !_scroll.hasClients || _scroll.offset < 65;

  @override
  void initState() {
    super.initState();

    for (final m in _recent[_cacheKey] ?? const <ChatMessage>[]) {
      _add(m);
    }
    _draft.addListener(_onText);
    unawaited(_restoreDraft());
    WidgetsBinding.instance.addObserver(this);
    socket?.on('message:new', _event);
    socket?.on('message:read', _receipt);
    socket?.on('connect', _connect);
    socket?.on('disconnect', _disconnect);
    _scroll.addListener(_scrollChanged);
    _timer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!_away && ModalRoute.of(context)?.isCurrent == true) {
        if (socket?.connected != true || _error != null) _sync();
        _mark();
      }
    });
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _away = state != AppLifecycleState.resumed;
    if (_away) _flush();
    if (!_away) _sync();
  }

  @override
  void dispose() {
    _remember();
    WidgetsBinding.instance.removeObserver(this);
    socket?.off('message:new', _event);
    socket?.off('message:read', _receipt);
    socket?.off('connect', _connect);
    socket?.off('disconnect', _disconnect);
    _timer?.cancel();
    _clearHighlight?.cancel();
    _scroll.dispose();
    _flush();
    _focus.dispose();
    _draft.dispose();
    super.dispose();
  }

  void _connect(dynamic _) {
    if (mounted) {
      setState(() {});
      _sync();
    }
  }

  void _disconnect(dynamic _) {
    if (mounted) setState(() {});
  }

  void _receipt(dynamic data) {
    if (mounted &&
        data is Map &&
        data['conversationId'] == chat.id &&
        data['userId'] != widget.currentUserId &&
        data['lastId'] is int) {
      setState(() => _seen = max(_seen, data['lastId'] as int));
    }
  }

  void _event(dynamic data) {
    if (!mounted || data is! Map || data['conversationId'] != chat.id) return;
    final m = ChatMessage.fromJson(Map<String, dynamic>.from(data));
    if (m.id <= 0 || _ids.contains(m.id)) return;
    setState(() {
      _add(m, live: true);

      // Only a complete history page can advance the sync cursor.
      // A live event can arrive before events missed during a disconnect.
    });
    _mark();
  }

  // Descending IDs keep the newest item at offset zero in a reversed list.
  void _add(ChatMessage m, {bool live = false, bool catchUp = false}) {
    if (!_ids.add(m.id)) return;
    if (!_first &&
        !_bottom &&
        m.senderId != widget.currentUserId &&
        (live || catchUp)) {
      _pendingCount++;
      if (_pendingCount == 1 || m.id < (_boundary ?? m.id)) _boundary = m.id;
    }
    if (live) {
      final now = DateTime.now();
      _arrivals.removeWhere((_, time) => now.difference(time).inSeconds >= 1);
      _arrivals[m.id] = now;
    }
    if (_items.isEmpty || m.id < _items.last.id) {
      _items.add(m);
      return;
    }
    int l = 0, h = _items.length;
    while (l < h) {
      final mid = (l + h) ~/ 2;
      if (_items[mid].id > m.id) {
        l = mid + 1;
      } else {
        h = mid;
      }
    }
    _items.insert(l, m);
  }

  String _describe(Object e) => e is ApiException
      ? ApiService.errorMessage(
          e,
          english: AppLocalizations.of(context).locale.languageCode == 'en',
        )
      : t('commonUnexpectedError');
  void _notice(String text) => bingoNotice(context, text);
  Future<void> _sync() async {
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        var next = _cursor;
        while (mounted) {
          final page = await ChatApiService.history(
            chat.id,
            after: _first ? null : next,
          );
          if (!mounted) return;
          final initial = _first;
          setState(() {
            _error = null;
            _seen = max(_seen, page.seen);
            for (final m in initial ? page.items.reversed : page.items) {
              _add(m, catchUp: !initial);
            }
            if (initial) {
              _more = page.items.length == 50;
              _boundary = unreadBoundary(_items, chat, widget.currentUserId);
            }
            _first = false;
          });
          _remember();
          if (page.items.isNotEmpty) {
            final last = page.items.last.id;
            if (!initial && last <= next) {
              throw const ApiException('INVALID_MESSAGE_CURSOR');
            }
            next = last;
          }
          _cursor = next;
          if (initial || page.items.length < 50) break;
        }
      } while (_again && mounted);
      WidgetsBinding.instance.addPostFrameCallback((_) => _mark());
    } catch (e) {
      if (mounted) {
        setState(() {
          if (e is ApiException &&
              const {
                'NOT_A_MEMBER',
                'HTTP_403',
                'SESSION_REVOKED',
                'AUTH_REQUIRED',
                'INVALID_OR_EXPIRED_TOKEN',
              }.contains(e.code)) {
            _items.clear();
            _ids.clear();
            _selected.clear();
            _reply = null;
            _recent.remove(_cacheKey);
            _first = true;
          }
          _error = _describe(e);
        });
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _loadOlder() async {
    if (_items.isEmpty || _older || !_more || _first) return;
    setState(() => _older = true);
    try {
      final p = await ChatApiService.history(chat.id, before: _items.last.id);
      if (!mounted) return;
      setState(() {
        for (final m in p.items.reversed) {
          _add(m);
        }
        _more = p.items.length == 50;
        _boundary ??= unreadBoundary(_items, chat, widget.currentUserId);
      });
    } catch (e) {
      if (mounted) _notice(_describe(e));
    } finally {
      if (mounted) setState(() => _older = false);
    }
  }

  void _scrollChanged() {
    if (_scroll.position.extentAfter < 180) _loadOlder();
    if (_bottom) {
      if (_showJump || _pendingCount > 0) {
        setState(() {
          _showJump = false;
          _pendingCount = 0;
        });
      }
      _mark();
    } else if (!_showJump) {
      setState(() => _showJump = true);
    }
  }

  Future<void> _mark() async {
    if (!mounted ||
        _away ||
        _busy ||
        _error != null ||
        !_bottom ||
        _items.isEmpty ||
        _first ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final id = _items.first.id;
    if (id <= _marked) return;
    _marked = id;
    try {
      await ChatApiService.request(
        'PUT',
        '/api/conversations/${chat.id}/read',
        body: {'lastId': id},
      );
    } catch (_) {
      if (_marked == id) _marked = 0;
    }
  }

  void _jump() {
    if (_scroll.hasClients) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(0);
        return;
      }
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 210),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _send() async {
    final original = _draft.text, body = original.trim(), reply = _reply;
    if (_sending || body.isEmpty) return;
    if (body.length > 5000) {
      _notice(t('chatsMessageTooLong'));
      return;
    }
    final key =
        _failedKey != null && _failedBody == body && _failedReply == reply?.id
        ? _failedKey!
        : List.generate(
            4,
            (_) => _random.nextInt(1 << 30).toRadixString(16).padLeft(8, '0'),
          ).join();
    final drafts = _drafts;
    _failedKey = key;
    _failedBody = body;
    _failedReply = reply?.id;
    _edited = true;
    _flush();
    setState(() => _sending = true);
    try {
      final m = await ChatApiService.sendMessage(
        chat.id,
        body,
        clientKey: key,
        replyTo: reply?.id,
      );
      unawaited(drafts.acknowledge(key));
      if (!mounted) return;
      if (_draft.text == original && _reply == reply) _draft.clear();
      if (_reply == reply) _reply = null;
      _failedKey = null;
      _edited = true;
      _flush();
      setState(() => _add(m, live: true));
      _jump();
    } catch (e) {
      if (mounted) _notice(_describe(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _profile() async {
    if (chat.peerUserId == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicProfileScreen(
          userId: chat.peerUserId!,
          fallbackName: title,
          fallbackUsername: chat.peerUsername,
          fromChat: true,
        ),
      ),
    );
    if (mounted) _sync();
  }

  void _pending(ChatAction action) => unavailable(context);
  Future<void> _search() async {
    final selected = await showModalBottomSheet<ChatMessage>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => MessageSearch(
        messages: _items,
        loadOlder: _more
            ? () async {
                if (!mounted) return false;
                await _loadOlder();
                return mounted && _more;
              }
            : null,
      ),
    );
    if (!mounted || selected == null) return;
    _focus.unfocus();
    final found = await revealMessage(
      _scroll,
      _items,
      selected,
      animate: !MediaQuery.disableAnimationsOf(context),
    );
    if (!mounted || !found) return;
    _clearHighlight?.cancel();
    setState(() => _highlight = selected.id);
    _clearHighlight = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _highlight = null);
    });
  }

  Future<void> _attach() async {
    final choice = await showAttachments(context);
    if (mounted && choice != null) _pending(choice);
  }

  void _answer(ChatMessage m) {
    setState(() => _reply = m);
    _changed();
    _focus.requestFocus();
  }

  Future<void> _actions(ChatMessage m) async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.check_circle_outline_rounded),
                title: Text(context.words('Выбрать', 'Select')),
                subtitle: Text(
                  m.body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.pop(c, 4),
              ),
              Text(
                t('chatQuickReply'),
                style: Theme.of(c).textTheme.labelMedium,
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (final emoji in const [
                    '❤️',
                    '👍',
                    '🔥',
                    '😂',
                    '🥰',
                    '👏',
                  ])
                    IconButton(
                      tooltip: emoji,
                      onPressed: () => Navigator.pop(c, emoji),
                      icon: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                ],
              ),
              const Divider(indent: 18, endIndent: 18),
              ListTile(
                leading: const Icon(Icons.reply_rounded),
                title: Text(t('reply')),
                onTap: () => Navigator.pop(c, 1),
              ),
              ListTile(
                leading: const Icon(Icons.ios_share_rounded),
                title: Text(context.words('Поделиться', 'Share')),
                onTap: () => Navigator.pop(c, 3),
              ),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: Text(t('copyText')),
                onTap: () => Navigator.pop(c, 2),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (result == 4) {
      _toggleSelection(m);
      return;
    }
    if (result == 3) {
      await shareText(context, m.body);
      return;
    }
    if (result == 2) {
      await Clipboard.setData(ClipboardData(text: m.body));
      if (mounted) _notice(t('copied'));
      return;
    }
    if (result is String) {
      if (_draft.text.isNotEmpty) {
        _notice(t('chatDraftBusy'));
        return;
      }
      _draft.value = TextEditingValue(
        text: result,
        selection: TextSelection.collapsed(offset: result.length),
      );
    }
    _answer(m);
  }

  String _day(DateTime date) {
    final now = DateTime.now();
    if (DateUtils.isSameDay(now, date)) return t('chatToday');
    if (DateUtils.isSameDay(DateTime(now.year, now.month, now.day - 1), date)) {
      return t('chatYesterday');
    }
    return MaterialLocalizations.of(context).formatMediumDate(date);
  }

  Widget _pill(Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      color: colors.surface.withValues(alpha: .97),
      borderRadius: BorderRadius.circular(32),
      border: Border.all(color: colors.outline.withValues(alpha: .45)),
      boxShadow: [
        BoxShadow(
          color: AppColors.shadow.withValues(alpha: dark ? 0.18 : 0.06),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
    child: _pill(
      ChatHeader(
        title: title,
        subtitle: socket?.connected == true || (socket == null && !_first)
            ? (chat.peerUsername.isNotEmpty ? '@${chat.peerUsername}' : '')
            : t('syncing'),
        avatarUrl: chat.peerAvatarUrl,
        onProfile: _profile,
        onCall: _pending,
        menu: PopupMenuButton<int>(
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (v) {
            switch (v) {
              case 7:
                _focus.unfocus();
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const ChatStyleScreen(),
                  ),
                );
              case 5:
                _search();
              case 6:
                unavailable(context);
              case 1:
                _profile();
              case 2:
                _sync();
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 1, child: Text(t('profileTitle'))),
            PopupMenuItem(
              value: 5,
              child: Text(context.words('Поиск сообщений', 'Search messages')),
            ),
            PopupMenuItem(
              value: 6,
              child: Text(
                context.words(
                  'Медиа и файлы · в разработке',
                  'Media and files · in development',
                ),
              ),
            ),
            PopupMenuItem(
              value: 7,
              child: Text(context.words('Оформление чатов', 'Chat appearance')),
            ),
            PopupMenuItem(value: 2, child: Text(t('refreshChat'))),
          ],
        ),
      ),
    ),
  );
  Widget _messageRow(ChatMessage m, Widget bubble) {
    final selected = _selected.contains(m.id);
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 170),
      decoration: BoxDecoration(
        color: selected || _highlight == m.id
            ? colors.primary.withValues(alpha: .16)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
      ),
      child: _selected.isEmpty
          ? bubble
          : Semantics(
              selected: selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _toggleSelection(m),
                onLongPress: () => _toggleSelection(m),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                    Expanded(child: IgnorePointer(child: bubble)),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _bubble(int i) {
    final m = _items[i], out = m.senderId == widget.currentUserId;
    bool same(ChatMessage x) =>
        x.senderId == m.senderId &&
        DateUtils.isSameDay(m.createdAt, x.createdAt) &&
        m.createdAt.difference(x.createdAt).inMinutes.abs() < 5;
    final end = i == 0 || _items[i - 1].id == _boundary || !same(_items[i - 1]);
    final start =
        m.id == _boundary || i + 1 == _items.length || !same(_items[i + 1]);
    final date =
        i + 1 == _items.length ||
        !DateUtils.isSameDay(m.createdAt, _items[i + 1].createdAt);
    final style = ChatStyle.current.value;
    final ink = style.ink(colors, out);
    final meta = out ? ink.withValues(alpha: .86) : colors.onSurfaceVariant;
    final radius = style.shape(out, start: start, end: end);

    final arrival = _arrivals[m.id];
    return Column(
      children: [
        if (date)
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: .9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _day(m.createdAt),
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        if (m.id == _boundary) const UnreadDivider(),
        _messageRow(
          m,
          ReplySwipe(
            onReply: () {
              if (_selected.isEmpty) _answer(m);
            },
            animate:
                arrival != null &&
                DateTime.now().difference(arrival).inMilliseconds < 350 &&
                !MediaQuery.disableAnimationsOf(context),
            child: Align(
              alignment: out ? Alignment.centerRight : Alignment.centerLeft,
              child: GestureDetector(
                onLongPress: () => _actions(m),

                child: Container(
                  margin: EdgeInsets.only(bottom: end ? 8 : 4),
                  padding: const EdgeInsets.fromLTRB(13, 9, 11, 6),
                  constraints: BoxConstraints(
                    maxWidth: min(500, Responsive(context).width * .81),
                  ),
                  decoration: BoxDecoration(
                    color: style.fill(colors, out),
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadow.withValues(alpha: .08),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (m.quote != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: out
                                ? ink.withValues(alpha: .15)
                                : colors.onSurface.withValues(alpha: .12),
                            border: Border(
                              left: BorderSide(
                                width: 3,
                                color: out
                                    ? ink.withValues(alpha: .8)
                                    : colors.onSurface,
                              ),
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            m.quote!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: ink,
                              fontSize: style.size - 3,
                            ),
                          ),
                        ),
                      Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 13,
                        runSpacing: 4,
                        children: [
                          Text(
                            m.body,
                            style: TextStyle(
                              fontSize: style.size,
                              height: 1.32,
                              color: ink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                bingoTime(m.createdAt),
                                style: TextStyle(fontSize: 11, color: meta),
                              ),
                              if (out) ...[
                                const SizedBox(width: 5),
                                Icon(
                                  m.id <= _seen
                                      ? Icons.done_all_rounded
                                      : Icons.check_rounded,
                                  size: 16,
                                  color: meta,
                                  semanticLabel: t(
                                    m.id <= _seen ? 'seen' : 'sent',
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _composer() => Padding(
    padding: const EdgeInsets.fromLTRB(10, 5, 10, 8),
    child: _pill(
      Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_reply != null)
              Row(
                children: [
                  const SizedBox(width: 12),
                  Icon(Icons.reply_rounded, color: colors.secondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _reply!.body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() => _reply = null);
                      _changed();
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: t('emoji'),
                  onPressed: _emoji,
                  icon: const Icon(Icons.sentiment_satisfied_alt_rounded),
                ),
                Expanded(
                  child: TextField(
                    controller: _draft,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: ChatStyle.current.value.size,
                    ),
                    decoration:
                        InputDecoration.collapsed(
                          hintText: t('chatsMessageHint'),
                        ).copyWith(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                        ),
                  ),
                ),
                IconButton(
                  tooltip: t('chatAttach'),
                  onPressed: _attach,
                  icon: const Icon(Icons.attach_file_rounded),
                ),
                ChatSendControl(draft: _draft, busy: _sending, onSend: _send),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  Future<void> _emoji() async {
    final symbol = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: GridView.count(
          shrinkWrap: true,
          crossAxisCount: 6,
          padding: const EdgeInsets.all(12),
          children: [
            for (final e
                in '🙂 😂 😍 🥹 😎 🤩 😁 🙃 😅 🤔 🥳 🤗 😭 😴 😳 😌 🫶 👀 ❤️ 💜 👍 🔥 ✨ 🎉'
                    .split(' '))
              InkWell(
                onTap: () => Navigator.pop(c, e),
                child: Center(
                  child: Text(e, style: const TextStyle(fontSize: 25)),
                ),
              ),
          ],
        ),
      ),
    );
    if (!mounted || symbol == null) return;
    final range = _draft.selection;
    final pos = range.isValid ? range.start : _draft.text.length;
    _draft.value = TextEditingValue(
      text: _draft.text.replaceRange(
        pos,
        range.isValid ? range.end : pos,
        symbol,
      ),
      selection: TextSelection.collapsed(offset: pos + symbol.length),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ChatStyle>(
    valueListenable: ChatStyle.current,
    builder: (context, style, _) => _conversation(style),
  );

  Widget _conversation(ChatStyle style) => PopScope(
    canPop: _selected.isEmpty,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && _selected.isNotEmpty) _closeSelection();
    },
    child: Scaffold(
      backgroundColor: colors.surfaceContainerLowest,
      body: Stack(
        children: [
          Positioned.fill(child: ChatWall(style)),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Column(
                  children: [
                    if (_selected.isEmpty)
                      _header()
                    else
                      SelectionBar(
                        count: _selected.length,
                        close: _closeSelection,
                        copy: _copySelected,
                        share: () =>
                            shareText(context, selectedText(_items, _selected)),
                      ),
                    if (_error != null)
                      TextButton(
                        onPressed: _sync,
                        child: Text(
                          '$_error · ${t('chatsRetry')}',
                          maxLines: 2,
                        ),
                      ),
                    Expanded(
                      child: _first && _items.isEmpty && _error == null
                          ? const BingoSkeleton(kind: SkeletonKind.messages)
                          : _items.isEmpty && _error != null
                          ? const SizedBox.shrink()
                          : _items.isEmpty
                          ? Center(
                              child: SingleChildScrollView(
                                child: BingoEmpty(
                                  title: context.words(
                                    'Здесь пока пусто',
                                    'No messages yet',
                                  ),
                                ),
                              ),
                            )
                          : Stack(
                              children: [
                                ListView.builder(
                                  controller: _scroll,
                                  reverse: true,
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  itemCount: _items.length + (_more ? 1 : 0),
                                  itemBuilder: (_, i) => i < _items.length
                                      ? KeyedSubtree(
                                          key: GlobalObjectKey(_items[i]),
                                          child: _bubble(i),
                                        )
                                      : Center(
                                          child: TextButton(
                                            onPressed: _older
                                                ? null
                                                : _loadOlder,
                                            child: Text(
                                              t(
                                                _older
                                                    ? 'syncing'
                                                    : 'loadOlder',
                                              ),
                                            ),
                                          ),
                                        ),
                                ),
                                if (_showJump || _pendingCount > 0)
                                  Positioned(
                                    right: 12,
                                    bottom: 10,
                                    child: FloatingActionButton.small(
                                      heroTag: null,
                                      onPressed: _jump,
                                      tooltip: context.words(
                                        'К последним сообщениям',
                                        'Latest messages',
                                      ),
                                      child: Badge.count(
                                        count: _pendingCount,
                                        isLabelVisible: _pendingCount > 0,
                                        maxCount: 99,
                                        child: const Icon(
                                          Icons.arrow_downward_rounded,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    if (_selected.isEmpty) _composer(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

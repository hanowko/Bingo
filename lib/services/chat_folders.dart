import 'package:shared_preferences/shared_preferences.dart';

import 'chat_api_service.dart';

enum ChatFolder { inbox, unread, favorites, archive }

enum ChatFlag { pinned, favorite, archived }

class ChatFolders {
  final int user;
  ChatFolders(this.user);
  final _flags = {for (final flag in ChatFlag.values) flag: <int>{}};
  bool has(ChatFlag flag, int id) => _flags[flag]!.contains(id);
  String _key(ChatFlag f) => 'bingo.folders.$user.${f.name}';
  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    for (final flag in ChatFlag.values) {
      _flags[flag] = (prefs.getStringList(_key(flag)) ?? [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
    }
  }

  Future<void> toggle(ChatFlag flag, int id) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = {..._flags[flag]!};
    if (!ids.remove(id)) ids.add(id);
    if (!await prefs.setStringList(
      _key(flag),
      ids.map((n) => n.toString()).toList(),
    )) {
      throw StateError('Storage');
    }
    _flags[flag] = ids;
  }

  List<ChatConversation> select(
    List<ChatConversation> rows,
    ChatFolder folder,
    String search,
  ) {
    final query = search.trim().toLowerCase();
    final pinned = <ChatConversation>[], others = <ChatConversation>[];
    for (final chat in rows) {
      final archived = has(ChatFlag.archived, chat.id);
      if (folder == ChatFolder.archive ? !archived : archived) continue;
      if (folder == ChatFolder.unread && chat.unreadCount == 0) continue;
      if (folder == ChatFolder.favorites && !has(ChatFlag.favorite, chat.id)) {
        continue;
      }
      if (query.isNotEmpty &&
          ![
            chat.peerDisplayName,
            chat.peerUsername,
            chat.lastMessage,
          ].any((s) => s.toLowerCase().contains(query))) {
        continue;
      }
      (has(ChatFlag.pinned, chat.id) ? pinned : others).add(chat);
    }
    return [...pinned, ...others];
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/app_update.dart';
import '../services/chat_api_service.dart';
import '../widgets/bingo_filters.dart';
import '../widgets/bingo_states.dart';
import '../widgets/bingo_ui.dart';
import '../widgets/people_picker.dart';
import '../widgets/user_avatar.dart';
import 'public_profile_screen.dart';

enum _Action { search, share, friend, favorite, remove }

enum _Tab { all, friends, phone }

class LocalContact {
  const LocalContact(this.user, {this.friend = false, this.favorite = false});
  final ChatUser user;
  final bool friend, favorite;
  Map<String, dynamic> toJson() => {
    'id': user.id,
    'username': user.username,
    'displayName': user.displayName,
    'avatarUrl': user.avatarUrl,
    'friend': friend,
    'favorite': favorite,
  };
  factory LocalContact.fromJson(Map<String, dynamic> v) => LocalContact(
    ChatUser.fromJson(v),
    friend: v['friend'] == true,
    favorite: v['favorite'] == true,
  );
}

String contactLetter(ChatUser u) {
  final first =
      personName(u)
          .replaceFirst('@', '')
          .characters
          .firstOrNull
          ?.toUpperCase() ??
      '';
  return RegExp(r'^\p{L}$', unicode: true).hasMatch(first) ? first : '#';
}

List<LocalContact> visibleContacts(
  Iterable<LocalContact> contacts,
  String input, {
  bool friends = false,
}) {
  String normalize(String s) => s.toLowerCase().replaceAll('ё', 'е');
  final q = normalize(input.trim().replaceFirst('@', ''));
  final rows = contacts
      .where(
        (c) =>
            (!friends || c.friend) &&
            (normalize(c.user.username).contains(q) ||
                normalize(c.user.displayName).contains(q)),
      )
      .toList();
  String sortKey(ChatUser u) => contactLetter(u) == '#'
      ? '\uffff'
      : contactLetter(u).replaceAll('Ё', 'Е\uffff');
  rows.sort((a, b) {
    final byLetter = sortKey(a.user).compareTo(sortKey(b.user));
    if (byLetter != 0) return byLetter;
    return normalize(personName(a.user))
        .compareTo(normalize(personName(b.user)));
  });
  return rows;
}

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({
    super.key,
    required this.me,
    required this.username,
    required this.recent,
    required this.write,
  });
  final int me;
  final String username;
  final List<ChatUser> recent;
  final Future<void> Function(ChatUser) write;
  @override
  State<ContactsScreen> createState() => _ContactsState();
}

class _ContactsState extends State<ContactsScreen> {
  static const storage = FlutterSecureStorage();
  String get key => 'bingo.contacts.${widget.me}';
  final search = TextEditingController();
  final scroll = ScrollController();
  final anchors = <String, GlobalKey>{};
  Map<int, LocalContact> entries = {};
  bool loading = true, failed = false, saving = false;
  _Tab tab = _Tab.all;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final raw = await storage.read(key: key);
      final updated = {for (final u in widget.recent) u.id: u};
      final contacts = <int, LocalContact>{};
      if (raw != null) {
        for (final json in jsonDecode(raw) as List) {
          final c = LocalContact.fromJson(json);
          if (c.user.id > 0 && c.user.id != widget.me) {
            contacts[c.user.id] = LocalContact(
              updated[c.user.id] ?? c.user,
              friend: c.friend,
              favorite: c.favorite,
            );
          }
        }
      }
      if (mounted) {
        setState(() {
          entries = contacts;
          loading = false;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          failed = true;
          loading = false;
        });
      }
    }
  }

  Future<void> save(
    int id,
    LocalContact? contact, {
    bool adding = false,
  }) async {
    if (loading || saving || failed) return;
    setState(() => saving = true);
    final next = {...entries};
    if (contact == null) {
      next.remove(id);
    } else {
      next[id] = contact;
    }
    try {
      await storage.write(key: key, value: jsonEncode(next.values.toList()));
      if (!mounted) return;
      setState(() {
        entries = next;
        if (adding) {
          tab = _Tab.all;
          search.clear();
        }
      });
      if (adding) {
        resetScroll();
        bingoNotice(
          context,
          context.words(
            'Контакт сохранён на устройстве',
            'Contact saved on this device',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        bingoNotice(
          context,
          context.words(
            'Не удалось сохранить контакты',
            'Could not save contacts',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void resetScroll() {
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void profile(ChatUser u) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PublicProfileScreen(
        userId: u.id,
        fallbackName: u.displayName,
        fallbackUsername: u.username,
      ),
    ),
  );
  Future<void> findPerson() async {
    final u = await pickPerson(
      context,
      me: widget.me,
      recent: widget.recent.where((p) => !entries.containsKey(p.id)).toList(),
      adding: true,
      query: search.text,
    );
    if (!mounted || u is! ChatUser) return;
    if (entries.containsKey(u.id)) {
      bingoNotice(
        context,
        context.words('Уже в контактах', 'Already in contacts'),
      );
      return;
    }
    await save(u.id, LocalContact(u), adding: true);
  }

  Future<void> add() async {
    final w = context.words;
    final result = await showModalBottomSheet<_Action>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                w('Добавить контакт', 'Add contact'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                ),
              ),
              const SizedBox(height: 12),
              BingoRow(
                Icons.search_rounded,
                w('По имени или никнейму', 'By name or username'),
                tap: () => Navigator.pop(c, _Action.search),
              ),
              if (widget.username.isNotEmpty)
                BingoRow(
                  Icons.ios_share_rounded,
                  w('Поделиться профилем', 'Share my profile'),
                  subtitle: '@${widget.username}',
                  tap: () => Navigator.pop(c, _Action.share),
                ),
              for (final (icon, label) in [
                (
                  Icons.phone_outlined,
                  w('По номеру телефона', 'By phone number'),
                ),
                (
                  Icons.qr_code_scanner_rounded,
                  w('Сканировать QR-код', 'Scan QR code'),
                ),
              ])
                ListTile(
                  enabled: false,
                  leading: Icon(icon),
                  title: Text(label),
                  subtitle: Text(w('В разработке', 'In development')),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (result == _Action.search) {
      await findPerson();
      return;
    }
    if (result == _Action.share) {
      await shareText(
        context,
        w(
          'Найди меня в Bingo по никнейму @${widget.username}',
          'Find me on Bingo as @${widget.username}',
        ),
      );
    }
  }

  Future<void> options(LocalContact c) async {
    final u = c.user, w = context.words;
    final action = await showModalBottomSheet<_Action>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (s) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  personName(u),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              BingoRow(
                c.favorite ? Icons.star_rounded : Icons.star_border_rounded,
                c.favorite
                    ? w('Убрать из избранных', 'Remove from favorites')
                    : w('В избранные', 'Add to favorites'),
                tap: () => Navigator.pop(s, _Action.favorite),
              ),
              BingoRow(
                Icons.people_outline_rounded,
                c.friend
                    ? w('Убрать из друзей', 'Remove from friends')
                    : w('Отметить как друга', 'Mark as friend'),
                subtitle: w('Только на этом устройстве', 'Only on this device'),
                tap: () => Navigator.pop(s, _Action.friend),
              ),
              ListTile(
                leading: Icon(
                  Icons.person_remove_outlined,
                  color: Theme.of(s).colorScheme.error,
                ),
                title: Text(w('Удалить контакт', 'Remove contact')),
                onTap: () => Navigator.pop(s, _Action.remove),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == _Action.remove) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (s) => AlertDialog(
          title: Text(w('Удалить контакт?', 'Remove contact?')),
          content: Text(
            w('Переписка останется в чатах.', 'Your chat will stay in Chats.'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(s, false),
              child: Text(w('Отмена', 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(s, true),
              child: Text(w('Удалить', 'Remove')),
            ),
          ],
        ),
      );
      if (mounted && yes == true) await save(u.id, null);
    } else {
      await save(
        u.id,
        LocalContact(
          u,
          friend: action == _Action.friend ? !c.friend : c.friend,
          favorite: action == _Action.favorite ? !c.favorite : c.favorite,
        ),
      );
    }
  }

  Widget section(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(17, 18, 14, 10),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
  Widget favorites(List<ChatUser> stars) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      children: [
        for (final u in stars)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => widget.write(u),
            onLongPress: () => options(entries[u.id]!),
            child: SizedBox(
              width: 86,
              child: Column(
                children: [
                  UserAvatar(
                    name: personName(u),
                    imageUrl: u.avatarUrl,
                    size: 52,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    personName(u).split(' ').first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  Widget letters(Iterable<String> alphabet) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 32,
      child: SingleChildScrollView(
        child: Column(
          children: [
            for (final letter in alphabet)
              InkWell(
                onTap: () {
                  final target = anchors[letter]?.currentContext;
                  if (target != null) {
                    Scrollable.ensureVisible(
                      target,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Center(
                    child: Text(
                      letter,
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget contactRow(ChatUser u, bool enabled) {
    final w = context.words;
    return PersonRow(
      u,
      onTap: () => profile(u),
      onLongPress: () => options(entries[u.id]!),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: w('Написать', 'Message'),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 21),
            onPressed: () => widget.write(u),
          ),
          IconButton(
            tooltip: w('Действия', 'More'),
            icon: const Icon(Icons.more_vert_rounded, size: 21),
            onPressed: enabled ? () => options(entries[u.id]!) : null,
          ),
        ],
      ),
    );
  }

  Widget directory(
    Map<String, List<ChatUser>> grouped,
    List<ChatUser> stars,
    bool searching,
    bool enabled,
  ) {
    final w = context.words;
    final colors = Theme.of(context).colorScheme;
    final index = grouped.length > 3;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!searching && tab == _Tab.all) ...[
                  ListTile(
                    minLeadingWidth: 24,
                    horizontalTitleGap: 12,
                    titleTextStyle: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: colors.onSurface,
                        ),
                    leading: Icon(
                      Icons.person_add_alt_1_outlined,
                      color: colors.primary,
                    ),
                    title: Text(w('Добавить контакт', 'Add contact')),
                    onTap: enabled ? add : null,
                  ),
                  ListTile(
                    minLeadingWidth: 24,
                    horizontalTitleGap: 12,
                    titleTextStyle: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: colors.onSurface,
                        ),
                    leading: Icon(
                      Icons.ios_share_rounded,
                      color: colors.primary,
                    ),
                    title: Text(w('Пригласить друзей', 'Invite friends')),
                    onTap: () => shareText(
                      context,
                      '${w("Присоединяйся к Bingo!", "Join me on Bingo!")}\nhttps://github.com/${AppUpdate.repository}/releases/latest',
                    ),
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  if (stars.isNotEmpty) ...[
                    section(w('Избранные', 'Favorites')),
                    favorites(stars),
                  ],
                ],
                if (grouped.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 38),
                    child: BingoEmpty(
                      title: searching
                          ? w('Никого не нашли', 'No matches')
                          : tab == _Tab.friends
                          ? w('Здесь пока пусто', 'No friends yet')
                          : w('Контактов пока нет', 'No contacts yet'),
                      action: searching
                          ? w('Искать в Bingo', 'Search Bingo')
                          : null,
                      onPressed: enabled ? findPerson : null,
                    ),
                  ),
                if (grouped.isNotEmpty && !searching)
                  section(
                    tab == _Tab.all
                        ? w('Все контакты', 'All contacts')
                        : w(
                            'Друзья на этом устройстве',
                            'Friends on this device',
                          ),
                  ),
                for (final group in grouped.entries) ...[
                  Padding(
                    key: anchors.putIfAbsent(group.key, () => GlobalKey()),
                    padding: const EdgeInsets.fromLTRB(18, 12, 16, 6),
                    child: Text(
                      group.key,
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  for (final u in group.value) contactRow(u, enabled),
                ],
              ],
            ),
          ),
        ),
        if (index) Center(child: letters(grouped.keys)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.words;
    final people = visibleContacts(
      entries.values,
      search.text,
      friends: tab == _Tab.friends,
    );
    final grouped = <String, List<ChatUser>>{};
    for (final c in people) {
      grouped.putIfAbsent(contactLetter(c.user), () => []).add(c.user);
    }
    final stars = people.where((c) => c.favorite).map((c) => c.user).toList();
    final searching = search.text.trim().isNotEmpty;
    final enabled = !loading && !saving && !failed;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          w('Контакты', 'Contacts'),
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: w('Добавить контакт', 'Add contact'),
            onPressed: enabled ? add : null,
            icon: const Icon(Icons.person_add_alt_1_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                if (tab != _Tab.phone)
                  BingoSearch(
                    hint: w('Поиск контактов', 'Search contacts'),
                    controller: search,
                    changed: () {
                      setState(() {});
                      resetScroll();
                    },
                  ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14, 0, 10, 8),
                  child: Row(
                    children: [
                      for (final f in _Tab.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: BingoFilter(
                            label: [
                              w('Все', 'All'),
                              w('Друзья', 'Friends'),
                              w('Телефон', 'Phone'),
                            ][f.index],
                            active: tab == f,
                            select: () {
                              FocusScope.of(context).unfocus();
                              setState(() {
                                tab = f;
                                search.clear();
                              });
                              resetScroll();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                if (saving) const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: tab == _Tab.phone
                      ? Center(
                          child: SingleChildScrollView(
                            child: BingoEmpty(
                              title: w(
                                'Синхронизация с телефоном в разработке',
                                'Phone sync is in development',
                              ),
                            ),
                          ),
                        )
                      : loading
                      ? const Center(
                          child: CircularProgressIndicator.adaptive(),
                        )
                      : failed
                      ? BingoEmpty(
                          title: w(
                            'Не удалось открыть контакты',
                            'Could not load contacts',
                          ),
                          action: w('Повторить', 'Retry'),
                          onPressed: load,
                        )
                      : directory(grouped, stars, searching, enabled),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

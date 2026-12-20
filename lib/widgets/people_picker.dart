import 'dart:async';

import 'package:flutter/material.dart';

import '../services/chat_api_service.dart';
import '../services/api_service.dart';
import 'bingo_states.dart';
import 'bingo_ui.dart';
import 'bingo_filters.dart';
import 'user_avatar.dart';

enum ComposeChoice { contacts, group, channel }

String personName(ChatUser u) =>
    u.displayName.trim().isEmpty ? '@${u.username}' : u.displayName.trim();

class PersonRow extends StatelessWidget {
  const PersonRow(
    this.user, {
    super.key,
    required this.onTap,
    this.trailing,
    this.onLongPress,
  });
  final ChatUser user;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.only(left: 12, right: 4),
    horizontalTitleGap: 10,
    leading: UserAvatar(
      name: personName(user),
      imageUrl: user.avatarUrl,
      size: MediaQuery.sizeOf(context).width < 360 ? 38 : 46,
    ),
    title: Text(
      personName(user),
      maxLines: MediaQuery.textScalerOf(context).scale(15) > 18 ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
    subtitle: user.username.isEmpty
        ? null
        : Text(
            '@${user.username}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
    trailing: trailing,
    onTap: onTap,
    onLongPress: onLongPress,
  );
}

// Returns a person or a compose action. The caller owns navigation.
Future<Object?> pickPerson(
  BuildContext context, {
  required int me,
  required List<ChatUser> recent,
  bool adding = false,
  String query = '',
}) => showModalBottomSheet<Object>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) =>
      PeoplePicker(me: me, recent: recent, adding: adding, query: query),
);

class PeoplePicker extends StatefulWidget {
  const PeoplePicker({
    super.key,
    required this.me,
    required this.recent,
    required this.adding,
    this.query = '',
    this.search = ChatApiService.searchUsers,
  });
  final int me;
  final List<ChatUser> recent;
  final bool adding;
  final String query;
  final Future<List<ChatUser>> Function(String) search;
  @override
  State<PeoplePicker> createState() => _PeoplePickerState();
}

class _PeoplePickerState extends State<PeoplePicker> {
  late final input = TextEditingController(text: widget.query);
  Timer? timer;
  int revision = 0;
  bool busy = false;
  Object? error;
  List<ChatUser> results = [];
  @override
  void initState() {
    super.initState();
    if (widget.query.trim().isNotEmpty) changed();
  }

  @override
  void dispose() {
    timer?.cancel();
    input.dispose();
    super.dispose();
  }

  void changed() {
    final request = ++revision;
    timer?.cancel();
    final q = input.text.trim().replaceFirst(RegExp(r'^@'), '');
    setState(() {
      busy = q.isNotEmpty;
      error = null;
      results = [];
    });
    if (q.isEmpty) return;
    timer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final people = await widget.search(q);
        if (mounted && revision == request) {
          setState(() {
            results = people.where((u) => u.id != widget.me).toList();
            busy = false;
          });
        }
      } catch (e) {
        if (mounted && revision == request) {
          setState(() {
            error = e;
            busy = false;
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = context.words;
    final searching = input.text.trim().isNotEmpty;
    final users = searching ? results : widget.recent;
    final title = widget.adding
        ? w('Добавить контакт', 'Add contact')
        : w('Новое сообщение', 'New message');
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: FractionallySizedBox(
            heightFactor: .94,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                BingoSearch(
                  hint: w('Имя или никнейм', 'Name or username'),
                  controller: input,
                  changed: changed,
                ),
                if (!searching && !widget.adding) ...[
                  for (final (choice, icon, label) in [
                    (
                      ComposeChoice.contacts,
                      Icons.person_outline_rounded,
                      w('Личная переписка', 'Direct message'),
                    ),
                    (
                      ComposeChoice.group,
                      Icons.group_outlined,
                      w('Создать группу', 'Create group'),
                    ),
                    (
                      ComposeChoice.channel,
                      Icons.campaign_outlined,
                      w('Создать канал', 'Create channel'),
                    ),
                  ])
                    BingoRow(
                      icon,
                      label,
                      tap: () => Navigator.pop(context, choice),
                    ),
                  const Divider(indent: 18, endIndent: 18),
                ],
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  )
                else if (error != null)
                  BingoEmpty(
                    title: error is ApiException
                        ? ApiService.errorMessage(
                            error as ApiException,
                            english:
                                Localizations.localeOf(context).languageCode ==
                                'en',
                          )
                        : w('Не удалось выполнить поиск', 'Search failed'),
                    action: w('Повторить', 'Retry'),
                    onPressed: changed,
                  )
                else if (users.isEmpty)
                  BingoEmpty(
                    title: searching
                        ? w('Никого не нашли', 'No matches')
                        : widget.adding
                        ? w(
                            'Найди человека по имени или никнейму',
                            'Search by name or username',
                          )
                        : w('Недавних чатов нет', 'No recent chats'),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(17, 12, 16, 6),
                    child: Text(
                      searching
                          ? w('Люди в Bingo', 'People on Bingo')
                          : w('Недавние', 'Recent'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  for (final u in users)
                    PersonRow(
                      u,
                      onTap: () => Navigator.pop(context, u),
                      trailing: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Icon(
                          widget.adding
                              ? Icons.person_add_alt_1_outlined
                              : Icons.chat_bubble_outline_rounded,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

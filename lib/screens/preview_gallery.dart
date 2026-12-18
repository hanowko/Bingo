import 'package:flutter/material.dart';

import '../widgets/bingo_ui.dart';
import '../widgets/bingo_background_pattern.dart';
import '../widgets/user_avatar.dart';

enum Prototype {
  story(Icons.auto_stories_outlined, 'Истории', 'Stories'),
  call(Icons.call_outlined, 'Аудиозвонок', 'Audio call'),
  video(Icons.videocam_outlined, 'Видеозвонок', 'Video call'),
  chat(
    Icons.chat_bubble_outline,
    'Сообщения и реакции',
    'Messages and reactions',
  ),
  forward(Icons.forward_rounded, 'Пересылка', 'Forwarding'),
  gallery(Icons.photo_library_outlined, 'Медиа и файлы', 'Media and files'),
  people(
    Icons.people_outline,
    'Подписчики и подписки',
    'Followers and following',
  ),
  roles(
    Icons.manage_accounts_outlined,
    'Управление сообществом',
    'Manage community',
  ),
  alerts(Icons.notifications_none, 'Уведомления', 'Notifications'),
  privacy(
    Icons.shield_outlined,
    'Приватность и устройства',
    'Privacy and devices',
  );

  const Prototype(this.icon, this.ru, this.en);
  final IconData icon;
  final String ru, en;
  String title(BuildContext c) => c.words(ru, en);
}

class PreviewGallery extends StatelessWidget {
  const PreviewGallery({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.words('В разработке', 'In development')),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.words(
              'Макеты с примерами данных. Камера и микрофон не включаются, изменения не сохраняются.',
              'Sample data only. Camera and microphone stay off. Changes are not saved.',
            ),
          ),
          const SizedBox(height: 18),
          BingoCard(
            children: [
              for (final item in Prototype.values)
                BingoRow(
                  item.icon,
                  item.title(context),
                  tap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PrototypeScreen(item),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class PrototypeScreen extends StatefulWidget {
  final Prototype page;
  const PrototypeScreen(this.page, {super.key});
  @override
  State<PrototypeScreen> createState() => _PreviewState();
}

class _PreviewState extends State<PrototypeScreen> {
  final selected = <int>{};
  int index = 0;
  void toggle(int i) => setState(() {
    if (!selected.remove(i)) selected.add(i);
  });
  @override
  Widget build(BuildContext context) {
    final w = context.words, c = Theme.of(context).colorScheme, p = widget.page;
    final people = [w('Лера', 'Lera'), w('Максим', 'Max'), w('Саша', 'Sasha')];
    final call = p == Prototype.call || p == Prototype.video;
    final story = p == Prototype.story;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          p.title(context),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(32),
          child: Container(
            width: double.infinity,
            color: c.primaryContainer,
            padding: const EdgeInsets.all(6),
            child: Text(
              w('Предпросмотр · пример данных', 'Preview · sample data'),
              textAlign: TextAlign.center,
              style: TextStyle(color: c.onPrimaryContainer, fontSize: 12),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            if (call || story || p == Prototype.chat)
              Positioned.fill(
                child: BingoBackgroundPattern(
                  isDark: c.brightness == Brightness.dark,
                ),
              ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (call) ...[
                  const SizedBox(height: 48),
                  Center(child: UserAvatar(name: people.first, size: 114)),
                  const SizedBox(height: 18),
                  Text(
                    people.first,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(w('Вызов…', 'Calling…'), textAlign: TextAlign.center),
                  const SizedBox(height: 65),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 12,
                    children: [
                      for (final i in [0, 1, if (p == Prototype.video) 2])
                        IconButton.filledTonal(
                          isSelected: selected.contains(i),
                          onPressed: () => toggle(i),
                          icon: Icon(
                            [Icons.mic, Icons.volume_up, Icons.videocam][i],
                          ),
                          selectedIcon: Icon(
                            [
                              Icons.mic_off,
                              Icons.volume_off,
                              Icons.videocam_off,
                            ][i],
                          ),
                        ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: c.error,
                          foregroundColor: c.onError,
                        ),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.call_end_rounded),
                      ),
                    ],
                  ),
                ] else if (story) ...[
                  BingoCard(
                    children: [
                      LinearProgressIndicator(value: (index + 1) / 3),
                      ListTile(
                        leading: UserAvatar(name: people[index]),
                        title: Text(people[index]),
                        subtitle: const Text('12:40'),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => index = (index + 1) % 3),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Image.asset(
                            'assets/images/maskots/maskot_${index + 1}.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          [
                            w('Привет, Bingo!', 'Hello, Bingo!'),
                            w('Как настроение?', 'How are you?'),
                            w('До встречи!', 'See you!'),
                          ][index],
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => unavailable(context),
                    icon: const Icon(Icons.add),
                    label: Text(w('Добавить историю', 'Add story')),
                  ),
                ] else if (p == Prototype.chat) ...[
                  ListTile(
                    leading: UserAvatar(name: people.first),
                    title: Text(people.first),
                    subtitle: Text(
                      w('В сети · печатает…', 'Online · typing…'),
                      style: TextStyle(color: c.primary),
                    ),
                  ),
                  BingoCard(
                    children: [
                      ListTile(
                        leading: IconButton.filled(
                          icon: const Icon(Icons.play_arrow),
                          onPressed: () => unavailable(context),
                        ),
                        title: Row(
                          children: [
                            for (int i = 1; i < 30; i++)
                              Expanded(
                                child: Container(
                                  height: 6 + (i * 29 % 30).toDouble(),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  color: c.primary,
                                ),
                              ),
                          ],
                        ),
                        subtitle: const Text('0:18'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final (i, emoji) in ['❤️', '👍', '🔥', '👏'].indexed)
                        FilterChip(
                          label: Text(emoji),
                          selected: selected.contains(i),
                          onSelected: (_) => toggle(i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: CircleAvatar(
                      radius: 75,
                      backgroundColor: c.primaryContainer,
                      child: IconButton.filled(
                        onPressed: () => unavailable(context),
                        icon: const Icon(Icons.play_arrow),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  BingoCard(
                    children: [
                      BingoRow(Icons.edit_outlined, w('Редактировать', 'Edit')),
                      BingoRow(Icons.push_pin_outlined, w('Закрепить', 'Pin')),
                      BingoRow(Icons.delete_outline, w('Удалить', 'Delete')),
                    ],
                  ),
                ] else if (p == Prototype.gallery) ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (i, name) in [
                        w('Фото', 'Photos'),
                        w('Файлы', 'Files'),
                      ].indexed)
                        ChoiceChip(
                          label: Text(name),
                          selected: index == i,
                          onSelected: (_) => setState(() => index = i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (index == 0)
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 3,
                      mainAxisSpacing: 5,
                      crossAxisSpacing: 5,
                      children: [
                        for (int i = 0; i < 6; i++)
                          Material(
                            color: i.isEven ? c.surface : c.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () => showDialog<void>(
                                context: context,
                                builder: (d) => Dialog(
                                  child: Stack(
                                    children: [
                                      InteractiveViewer(
                                        child: Image.asset(
                                          'assets/images/maskots/maskot_${i + 1}.png',
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close),
                                        onPressed: () => Navigator.pop(d),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              child: Image.asset(
                                'assets/images/maskots/maskot_${i + 1}.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                      ],
                    )
                  else
                    BingoCard(
                      children: [
                        for (final file in ['Bingo.pdf', 'Notes.txt'])
                          BingoRow(Icons.description_outlined, file),
                      ],
                    ),
                ] else if (p == Prototype.privacy) ...[
                  BingoCard(
                    children: [
                      for (final (i, label) in [
                        w('Показывать статус', 'Show status'),
                        w('Звук сообщений', 'Message sounds'),
                        w('Предпросмотр текста', 'Message previews'),
                      ].indexed)
                        SwitchListTile(
                          title: Text(label),
                          value: selected.contains(i),
                          onChanged: (_) => toggle(i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  BingoCard(
                    children: [
                      BingoRow(
                        Icons.smartphone,
                        'Android',
                        subtitle: w('Текущий сеанс', 'Current session'),
                      ),
                      BingoRow(
                        Icons.desktop_windows,
                        'Windows',
                        subtitle: w('Вчера', 'Yesterday'),
                      ),
                    ],
                  ),
                ] else ...[
                  if (p == Prototype.people)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final (i, name) in [
                          w('Подписчики', 'Followers'),
                          w('Подписки', 'Following'),
                        ].indexed)
                          ChoiceChip(
                            label: Text(name),
                            selected: index == i,
                            onSelected: (_) => setState(() => index = i),
                          ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  BingoCard(
                    children: [
                      for (final (i, person)
                          in people.take(index == 0 ? 3 : 2).indexed)
                        ListTile(
                          leading: UserAvatar(name: person),
                          title: Text(person),
                          subtitle: Text(switch (p) {
                            Prototype.alerts => [
                              w('Новый комментарий', 'New comment'),
                              w('Оценка публикации', 'Post liked'),
                              w('Новый подписчик', 'New follower'),
                            ][i],
                            Prototype.roles =>
                              selected.contains(i)
                                  ? w('Модератор', 'Moderator')
                                  : w('Участник', 'Member'),
                            _ => '@${person.toLowerCase()}',
                          }),
                          trailing: p == Prototype.alerts
                              ? const Text('12:40')
                              : Icon(
                                  selected.contains(i)
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                ),
                          onTap: p == Prototype.alerts ? null : () => toggle(i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (p != Prototype.alerts)
                    FilledButton(
                      onPressed: () => unavailable(context),
                      child: Text(
                        p == Prototype.forward
                            ? w('Переслать', 'Forward')
                            : w('Сохранить', 'Save'),
                      ),
                    ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

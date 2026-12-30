import 'chat_style_screen.dart';
import '../screens/preview_gallery.dart';
import '../widgets/bingo_ui.dart';
import '../services/api_service.dart';
import '../services/session_store.dart';
import '../widgets/user_avatar.dart';
import 'logout_screen.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/theme/appearance.dart';
import '../l10n/app_localizations.dart';
import '../widgets/bingo_background_pattern.dart';
import '../widgets/update_banner.dart';

class SettingsHub extends StatelessWidget {
  final Future<void> Function()? onLogout;
  const SettingsHub({super.key, this.onLogout});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context).text;
    final w = context.words;
    final c = context.palette;
    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    return Scaffold(
      appBar: AppBar(title: Text(t('bingoSettings'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
          children: [
            BingoCard(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: UserAvatar(
                    name: SessionStore.nickname.value ?? 'Bingo',
                    imageUrl: SessionStore.avatar.value,
                    size: 54,
                  ),
                  title: Text(
                    SessionStore.nickname.value ?? 'Bingo',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(w('Мой аккаунт', 'My account')),
                ),
                BingoRow(
                  Icons.palette_outlined,
                  w('Внешний вид', 'Appearance'),
                  subtitle: w(
                    'Тема, цвет, шрифт и фон',
                    'Theme, color, text and background',
                  ),
                  tap: () => open(const SettingsScreen()),
                ),
                BingoRow(
                  Icons.chat_bubble_outline_rounded,
                  w('Оформление чатов', 'Chat appearance'),
                  subtitle: w(
                    'Обои, сообщения и размер текста',
                    'Wallpaper, bubbles and text size',
                  ),
                  tap: () => open(const ChatStyleScreen()),
                ),
                BingoRow(
                  Icons.translate_rounded,
                  t('bingoLanguage'),
                  subtitle: Localizations.localeOf(context).languageCode == 'ru'
                      ? 'Русский'
                      : 'English',
                  tap: () => showModalBottomSheet<void>(
                    context: context,
                    showDragHandle: true,
                    builder: (s) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final lang in ['ru', 'en'])
                            ListTile(
                              title: Text(lang == 'ru' ? 'Русский' : 'English'),
                              trailing:
                                  Appearance.current.locale.languageCode == lang
                                  ? Icon(Icons.check, color: c.primary)
                                  : null,
                              onTap: () {
                                Navigator.pop(s);
                                Appearance.current.change(locale: Locale(lang));
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            BingoCard(
              children: [
                BingoRow(
                  Icons.notifications_none_rounded,
                  w('Уведомления и звуки', 'Notifications and sounds'),
                ),
                BingoRow(
                  Icons.lock_outline_rounded,
                  w('Конфиденциальность', 'Privacy'),
                ),
                BingoRow(Icons.shield_outlined, w('Безопасность', 'Security')),
                BingoRow(
                  Icons.devices_rounded,
                  w('Активные устройства', 'Devices'),
                ),
                BingoRow(
                  Icons.storage_rounded,
                  w('Данные и память', 'Data and storage'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            BingoCard(
              children: [
                BingoRow(
                  Icons.help_outline_rounded,
                  w('Помощь', 'Help'),
                  tap: () => open(const _Guide()),
                ),
                BingoRow(
                  Icons.info_outline_rounded,
                  t('bingoAbout'),
                  subtitle: t('bingoCheck'),
                  tap: () => open(const SettingsScreen(about: true)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: c.error,
                minimumSize: const Size(0, 50),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: Text(t('feedLogout')),
              onPressed: () => open(
                LogoutScreen(onLogout: onLogout ?? ApiService.clearToken),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Guide extends StatelessWidget {
  const _Guide();
  @override
  Widget build(BuildContext context) {
    final w = context.words;
    return Scaffold(
      appBar: AppBar(title: Text(w('Помощь', 'Help'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: BingoCard(
              children: [
                BingoRow(
                  Icons.dashboard_customize_outlined,
                  w('В разработке', 'In development'),
                  subtitle: w(
                    'Предпросмотр новых экранов',
                    'Preview upcoming screens',
                  ),
                  tap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const PreviewGallery(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final pair in [
            (
              w('Как закрепить чат?', 'How do I pin a chat?'),
              w(
                'Удерживай диалог в списке. Там же можно добавить его в избранное или архив. Папки хранятся на этом устройстве.',
                'Hold a conversation to pin it, favorite it or archive it. Folders are stored on this device.',
              ),
            ),
            (
              w('Как найти сообщение?', 'How do I find a message?'),
              w(
                'Открой меню переписки и выбери поиск. Для поиска по более старым сообщениям сначала прокрути чат вверх.',
                'Open the chat menu and select search. Scroll up first to load older messages.',
              ),
            ),
            (
              w('Как ответить?', 'How do I reply?'),
              w(
                'Смахни сообщение в сторону или удерживай его и выбери ответ.',
                'Swipe a message or hold it and select Reply.',
              ),
            ),
            (
              w('Почему появляется маскот?', 'Why does the mascot appear?'),
              w(
                'Эта функция ещё в разработке. Действие не выполняется и данные не отправляются.',
                'That feature is still in development. No action was taken or data sent.',
              ),
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BingoCard(
                children: [
                  ExpansionTile(
                    title: Text(pair.$1),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                        child: Text(pair.$2),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final bool about;
  const SettingsScreen({super.key, this.about = false});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final prefs = Appearance.current;
  late final info = PackageInfo.fromPlatform();
  bool checking = false;
  String t(String key) => AppLocalizations.of(context).text(key);

  Future<void> check() async {
    if (checking) return;
    setState(() => checking = true);
    try {
      await UpdateBanner.checkNow(context);
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Future<void> customColor() async {
    final color = await showDialog<int>(
      context: context,
      builder: (_) => const _CustomColor(),
    );
    if (color != null && mounted) prefs.change(accent: color);
  }

  Widget section(String name, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 21),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.about || name != 'bingoAbout')
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 0, 5, 9),
            child: Text(
              t(name),
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        Material(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    ),
  );

  Widget choices<T>(Map<T, String> values, T current, ValueChanged<T> choose) =>
      Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            for (final entry in values.entries)
              Expanded(
                child: Semantics(
                  selected: current == entry.key,
                  button: true,
                  child: InkWell(
                    onTap: () => choose(entry.key),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: prefs.motion ? 160 : 0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: current == entry.key
                            ? context.palette.primary
                            : Colors.transparent,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 4,
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: current == entry.key
                                  ? context.palette.onPrimary
                                  : context.palette.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget slider(
    String name,
    double value,
    double min,
    double max,
    int divisions,
    ValueChanged<double> change,
  ) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t(name),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${(value * 100).round()}%',
                style: TextStyle(color: context.palette.onSurfaceVariant),
              ),
            ],
          ),
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: change,
        ),
      ],
    ),
  );

  Widget bubble(String text, bool mine) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: mine ? context.palette.primary : context.palette.surface,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(19),
          topRight: const Radius.circular(19),
          bottomLeft: Radius.circular(mine ? 19 : 5),
          bottomRight: Radius.circular(mine ? 5 : 19),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: mine
                    ? context.palette.onPrimary
                    : context.palette.onSurface,
              ),
            ),
          ),
          if (mine) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.done_all_rounded,
              size: 17,
              color: context.palette.onPrimary,
            ),
          ],
        ],
      ),
    ),
  );

  Widget preview() => Container(
    decoration: BoxDecoration(
      color: context.palette.surfaceContainerLowest,
      border: Border.all(color: context.palette.outline),
      borderRadius: BorderRadius.circular(24),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned.fill(
          child: BingoBackgroundPattern(
            isDark: Theme.of(context).brightness == Brightness.dark,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              bubble(t('bingoExampleIn'), false),
              bubble(t('bingoExampleOut'), true),
            ],
          ),
        ),
      ],
    ),
  );

  Widget swatch(int index) {
    final custom = index == Appearance.swatches.length;
    final selected = custom
        ? !Appearance.swatches.contains(prefs.accent)
        : prefs.accent == Appearance.swatches[index];
    final ink = custom
        ? context.palette.primary
        : index == 0
        ? context.palette.onSurface
        : Color(Appearance.swatches[index]);
    final label = t('bingoColor$index');
    return Semantics(
      selected: selected,
      button: true,
      child: Tooltip(
        message: label,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: custom
              ? customColor
              : () => prefs.change(accent: Appearance.swatches[index]),
          child: Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? context.palette.onSurface
                    : Colors.transparent,
                width: 1.6,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: custom && !selected
                    ? context.palette.primaryContainer
                    : ink,
                shape: BoxShape.circle,
              ),
              child: Icon(
                custom
                    ? Icons.colorize_rounded
                    : selected
                    ? Icons.check_rounded
                    : null,
                size: 20,
                color: custom && !selected
                    ? context.palette.onSurface
                    : ink.computeLuminance() > .179
                    ? Colors.black
                    : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: prefs,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        backgroundColor: context.palette.surfaceContainerLowest,
        centerTitle: true,
        title: Text(
          widget.about
              ? t('bingoAbout')
              : context.words('Внешний вид', 'Appearance'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                if (!widget.about) ...[
                  preview(),
                  section('bingoTheme', [
                    choices(
                      {
                        ThemeMode.light: t('bingoLight'),
                        ThemeMode.dark: t('bingoDark'),
                        ThemeMode.system: t('bingoAuto'),
                      },
                      prefs.mode,
                      (v) => prefs.change(mode: v),
                    ),
                  ]),
                  section('bingoAccent', [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 14,
                      ),
                      child: LayoutBuilder(
                        builder: (_, bounds) {
                          final count = Appearance.swatches.length + 1;
                          final columns = bounds.maxWidth >= count * 52
                              ? count
                              : 4;
                          return Wrap(
                            runSpacing: 8,
                            children: List.generate(
                              count,
                              (i) => SizedBox(
                                width: bounds.maxWidth / columns,
                                child: Center(child: swatch(i)),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ]),
                  section('bingoView', [
                    slider(
                      'bingoScale',
                      prefs.scale,
                      .9,
                      1.2,
                      6,
                      (v) => prefs.change(scale: v),
                    ),
                    slider(
                      'bingoPattern',
                      prefs.pattern,
                      0,
                      2,
                      20,
                      (v) => prefs.change(pattern: v),
                    ),
                    SwitchListTile.adaptive(
                      title: Text(t('bingoMotion')),
                      value: prefs.motion,
                      onChanged: (v) => prefs.change(motion: v),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(Icons.restart_alt_rounded),
                      title: Text(t('bingoReset')),
                      onTap: () => prefs.change(
                        mode: ThemeMode.dark,
                        accent: 0,
                        scale: 1,
                        pattern: 1,
                        motion: true,
                      ),
                    ),
                  ]),
                  section('bingoLanguage', [
                    choices(
                      {'ru': 'Русский', 'en': 'English'},
                      prefs.locale.languageCode,
                      (v) => prefs.change(locale: Locale(v)),
                    ),
                  ]),
                ],
                section('bingoAbout', [
                  FutureBuilder<PackageInfo>(
                    future: info,
                    builder: (context, result) {
                      final data = result.data;
                      final supported =
                          !kIsWeb &&
                          defaultTargetPlatform == TargetPlatform.android &&
                          data?.packageName == 'com.hanowko.bingo';
                      return Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.info_outline_rounded),
                            title: Text(
                              data == null
                                  ? 'Bingo'
                                  : 'Bingo ${data.version} (${data.buildNumber})',
                            ),
                            subtitle: Text(t('bingoNews')),
                          ),
                          if (supported)
                            ListTile(
                              leading: const Icon(Icons.system_update_alt),
                              title: Text(t('bingoCheck')),
                              onTap: checking ? null : check,
                              trailing: checking
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.chevron_right_rounded),
                            ),
                        ],
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(t('bingoLicenses')),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'Bingo',
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _CustomColor extends StatefulWidget {
  const _CustomColor();
  @override
  State<_CustomColor> createState() => _CustomColorState();
}

class _CustomColorState extends State<_CustomColor> {
  int? value;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context).text;
    return AlertDialog(
      title: Text(t('bingoColor7')),
      content: TextField(
        autofocus: true,
        maxLength: 7,
        decoration: InputDecoration(
          hintText: '#4080FF',
          prefixIcon: Icon(
            Icons.circle,
            color: value == null ? context.palette.outline : Color(value!),
          ),
        ),
        onChanged: (s) => setState(() {
          final hex = s.trim().replaceFirst(RegExp('^#'), '');
          value = RegExp(r'^[a-fA-F0-9]{6}$').hasMatch(hex)
              ? 0xff000000 | int.parse(hex, radix: 16)
              : null;
        }),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: value == null ? null : () => Navigator.pop(context, value),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }
}

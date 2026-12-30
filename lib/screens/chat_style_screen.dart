import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/chat_style.dart';
import '../widgets/bingo_ui.dart';
import '../widgets/chat_wall.dart';

class ChatStyleScreen extends StatefulWidget {
  const ChatStyleScreen({super.key, this.allowPhoto = true});
  final bool allowPhoto;
  @override
  State<ChatStyleScreen> createState() => _Editor();
}

class _Editor extends State<ChatStyleScreen> {
  late ChatStyle draft = widget.allowPhoto
      ? ChatStyle.current.value
      : ChatStyle.current.value.copy(wall: ChatStyle.current.value.wall);
  bool busy = false;
  String w(String ru, String en) => context.words(ru, en);
  ColorScheme get c => Theme.of(context).colorScheme;

  Future<void> pick() async {
    setState(() => busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1920,
        imageQuality: 86,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 12000000) throw const FormatException();
      final buffer = await ui.ImmutableBuffer.fromUint8List(
        await file.readAsBytes(),
      );
      final codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (width, height) {
          final scale = (width > height ? 1920 / width : 1920 / height).clamp(
            0.0,
            1.0,
          );
          return ui.TargetImageSize(
            width: (width * scale).round().clamp(1, 1920),
            height: (height * scale).round().clamp(1, 1920),
          );
        },
      );
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          if (data == null || data.lengthInBytes > 6000000) {
            throw const FormatException();
          }
          if (mounted) {
            setState(
              () => draft = draft.copy(photo: data.buffer.asUint8List()),
            );
          }
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      if (mounted) {
        bingoNotice(
          context,
          w(
            'Не удалось открыть фото. Выберите другое изображение.',
            'Unable to open photo. Choose another image.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    setState(() => busy = true);
    try {
      await ChatStyle.apply(draft);
      if (mounted) {
        setState(() => busy = false);
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        bingoNotice(
          context,
          w('Не удалось сохранить оформление', 'Could not save chat style'),
        );
      }
    }
  }

  Widget bubble(String text, bool out, String time) {
    final ink = draft.ink(c, out);
    return Align(
      alignment: out ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(13, 9, 11, 6),
        decoration: BoxDecoration(
          color: draft.fill(c, out),
          borderRadius: draft.shape(out),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          alignment: WrapAlignment.end,
          spacing: 13,
          runSpacing: 4,
          children: [
            Text(
              text,
              style: TextStyle(
                fontSize: draft.size,
                height: 1.32,
                color: ink,
                fontWeight: FontWeight.w500,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 11,
                    color: ink.withValues(alpha: .86),
                  ),
                ),
                if (out) ...[
                  const SizedBox(width: 5),
                  Icon(Icons.done_all_rounded, size: 16, color: ink),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget preview() => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: Stack(
      children: [
        Positioned.fill(child: ChatWall(draft)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              bubble(
                w('Где встречаемся?', 'Where shall we meet?'),
                false,
                '18:04',
              ),
              bubble(
                w('У фонтана в семь', 'At the fountain at seven'),
                true,
                '18:05',
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget label(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 9),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  );

  Widget choose(
    String name,
    bool selected,
    BoxDecoration fill,
    VoidCallback tap, {
    Widget? icon,
    bool round = false,
    Color ink = Colors.white,
  }) {
    final radius = BorderRadius.circular(round ? 30 : 14);
    return Flexible(
      child: Center(
        child: Semantics(
          selected: selected,
          button: true,
          label: name,
          child: Tooltip(
            message: name,
            excludeFromSemantics: true,
            child: InkWell(
              borderRadius: radius,
              onTap: tap,
              child: Container(
                width: round ? 48 : 60,
                height: round ? 48 : 72,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    width: 2,
                    color: selected ? c.primary : Colors.transparent,
                  ),
                ),
                child: Container(
                  decoration: fill.copyWith(
                    borderRadius: BorderRadius.circular(round ? 26 : 10),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? Icon(Icons.check_rounded, color: ink, size: 22)
                      : icon,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget control(
    String name,
    double value,
    double low,
    double high,
    int steps,
    ValueChanged<double> change, {
    String? suffix,
  }) {
    final text = suffix ?? value.round().toString();
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              text,
              style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Semantics(
          label: name,
          child: Slider(
            value: value,
            min: low,
            max: high,
            divisions: steps,
            label: text,
            onChanged: change,
          ),
        ),
      ],
    );
  }

  Widget controls() {
    final tones = [
      w('Как в приложении', 'App accent'),
      w('Океан', 'Ocean'),
      w('Ирис', 'Iris'),
      w('Хвоя', 'Pine'),
      w('Ягода', 'Berry'),
      w('Терракота', 'Clay'),
      w('Графит', 'Graphite'),
    ];
    final names = [
      w('Системный фон', 'Theme background'),
      w('Небо', 'Sky'),
      w('Мята', 'Mint'),
      w('Рассвет', 'Sunrise'),
      w('Сумерки', 'Dusk'),
      w('Глубина', 'Deep sea'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        label(w('Цвет моих сообщений', 'My message color')),
        Row(
          children: [
            for (var i = 0; i < tones.length; i++)
              choose(
                tones[i],
                draft.tint == i,
                BoxDecoration(color: draft.copy(tint: i).fill(c, true)),
                () => setState(() => draft = draft.copy(tint: i)),
                round: true,
                ink: i == 0 ? c.onPrimary : Colors.white,
                icon: i == 0
                    ? Icon(
                        Icons.auto_awesome_outlined,
                        color: c.onPrimary,
                        size: 18,
                      )
                    : null,
              ),
          ],
        ),
        label(w('Фон переписки', 'Wallpaper')),
        Row(
          children: [
            for (var i = 0; i < names.length; i++)
              choose(
                names[i],
                draft.photo == null && draft.wall == i,
                BoxDecoration(
                  gradient: ChatStyle(wall: i).gradient,
                  color: c.surfaceContainerHighest,
                ),
                () => setState(() => draft = draft.copy(wall: i)),
                ink: i == 0
                    ? c.onSurface
                    : i < 4
                    ? Colors.black87
                    : Colors.white,
                icon: i == 0
                    ? Icon(Icons.brightness_6_outlined, color: c.onSurface)
                    : null,
              ),
          ],
        ),
        if (!kIsWeb && widget.allowPhoto)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: pick,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                draft.photo == null
                    ? w('Выбрать фото', 'Choose photo')
                    : w('Заменить фото', 'Change photo'),
              ),
            ),
          ),
        if (draft.photo != null)
          control(
            w('Затемнение', 'Dimming'),
            draft.shade,
            0,
            .8,
            16,
            (v) => setState(() => draft = draft.copy(shade: v)),
            suffix: '${(draft.shade * 100).round()}%',
          )
        else
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(w('Узор Bingo', 'Bingo pattern')),
            value: draft.pattern,
            onChanged: (v) => setState(() => draft = draft.copy(pattern: v)),
          ),
        const Divider(),
        const SizedBox(height: 14),
        control(
          w('Размер текста', 'Text size'),
          draft.size,
          13,
          22,
          9,
          (v) => setState(() => draft = draft.copy(size: v)),
        ),
        control(
          w('Скругление углов', 'Corner radius'),
          draft.radius,
          4,
          26,
          22,
          (v) => setState(() => draft = draft.copy(radius: v)),
        ),
        TextButton.icon(
          icon: const Icon(Icons.restart_alt_rounded),
          onPressed: () => setState(() => draft = const ChatStyle()),
          label: Text(w('Сбросить оформление', 'Reset style')),
        ),
        Text(
          !widget.allowPhoto
              ? w(
                  'Для всех чатов на этом устройстве. После входа можно выбрать своё фото.',
                  'Applies to all chats on this device. Sign in to choose your own photo.',
                )
              : w(
                  'Для всех чатов на этом устройстве. Фото остаётся на устройстве до смены фона или выхода из аккаунта.',
                  'For all chats on this device. Your photo stays on this device until you replace it or sign out.',
                ),
          style: TextStyle(fontSize: 12, color: c.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          w('Оформление чатов', 'Chat appearance'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: AbsorbPointer(
              absorbing: busy,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final pin =
                        bounds.maxHeight > 460 &&
                        MediaQuery.textScalerOf(context).scale(22) < 30;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (pin) preview(),
                        Expanded(
                          child: ListView(
                            padding: EdgeInsets.zero,
                            children: [if (!pin) preview(), controls()],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            onPressed: busy ? null : save,
                            child: busy
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(w('Применить', 'Apply')),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

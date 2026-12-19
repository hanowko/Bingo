import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

extension BingoWords on BuildContext {
  String words(String ru, String en) =>
      Localizations.localeOf(this).languageCode == 'ru' ? ru : en;
}

String bingoTime(DateTime value) => [
  value.hour,
  value.minute,
].map((n) => n.toString().padLeft(2, '0')).join(':');

OverlayEntry? _notice;
void bingoNotice(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _notice?.remove();
  final entry = OverlayEntry(
    builder: (c) => Positioned(
      top: 0,
      left: 16,
      right: 16,
      child: IgnorePointer(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(top: kToolbarHeight + 12),
              child: Material(
                elevation: 6,
                color: Theme.of(c).colorScheme.inverseSurface,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Text(
                    message,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(c).colorScheme.onInverseSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  _notice = entry;
  overlay.insert(entry);
  Timer(const Duration(seconds: 3), () {
    if (identical(_notice, entry)) {
      entry.remove();
      _notice = null;
    }
  });
}

Future<void> unavailable(BuildContext context, {String? feature}) async {
  FocusScope.of(context).unfocus();
  await showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: .64),
    builder: (c) {
      final close = c.words('Закрыть', 'Close');
      final colors = Theme.of(c).colorScheme;
      return Dialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 330),
          child: SingleChildScrollView(
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/maskots/maskot_8.png',
                        height: 126,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        c.words(
                          'Ой, что-то не так',
                          'Oops, something went wrong',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        feature == null
                            ? c.words(
                                'Пока эта функция недоступна.',
                                'This feature is not available yet.',
                              )
                            : c.words(
                                '«$feature» пока недоступно.',
                                '“$feature” is not available yet.',
                              ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          height: 1.4,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(c),
                          child: Text(close),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 5,
                  top: 5,
                  child: IconButton(
                    tooltip: close,
                    onPressed: () => Navigator.pop(c),
                    icon: const Icon(Icons.close_rounded, size: 21),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class BingoCard extends StatelessWidget {
  final List<Widget> children;
  const BingoCard({super.key, required this.children});
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    ),
  );
}

class BingoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? tap;
  const BingoRow(this.icon, this.title, {super.key, this.subtitle, this.tap});
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
    title: Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    subtitle: tap == null
        ? Text(context.words("В разработке", "In development"))
        : subtitle == null
        ? null
        : Text(subtitle!),
    trailing: tap == null
        ? null
        : const Icon(Icons.chevron_right_rounded, size: 19),
    onTap: tap ?? () => unavailable(context),
  );
}

Future<void> shareText(BuildContext context, String text) async {
  await showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              c.words('Поделиться', 'Share'),
              style: Theme.of(c).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            Text(text, maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            BingoRow(
              Icons.copy_rounded,
              c.words('Копировать текст', 'Copy text'),
              tap: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (c.mounted) {
                  bingoNotice(c, c.words('Скопировано', 'Copied'));
                  Navigator.pop(c);
                }
              },
            ),
            BingoRow(
              Icons.ios_share_rounded,
              c.words('Другие приложения', 'Other apps'),
              tap: () async {
                try {
                  await const MethodChannel('bingo/share')
                      .invokeMethod('text', text);
                  if (c.mounted) Navigator.pop(c);
                } catch (_) {
                  if (c.mounted) unavailable(c);
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

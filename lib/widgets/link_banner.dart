import 'package:flutter/material.dart';

import '../services/mobile_reads.dart';

class LinkBanner extends StatelessWidget {
  final Widget child;
  const LinkBanner({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      child,
      ValueListenableBuilder<LinkState>(
        valueListenable: MobileReads.state,
        builder: (context, state, _) {
          if (state == LinkState.online) return const SizedBox.shrink();
          final en = Localizations.localeOf(context).languageCode == 'en';
          final (text, icon) = switch (state) {
            LinkState.waiting => (
              en ? 'Waiting for server' : 'Ожидание связи с сервером',
              Icons.cloud_off_outlined,
            ),
            LinkState.restored => (
              en ? 'Connected' : 'Соединение восстановлено',
              Icons.cloud_done_outlined,
            ),
            _ => (en ? 'Reconnecting…' : 'Подключение…', Icons.sync),
          };
          return IgnorePointer(
            child: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Material(
                  color: Theme.of(context).colorScheme.inverseSurface,
                  borderRadius: BorderRadius.circular(20),
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 16,
                          color: Theme.of(context).colorScheme.onInverseSurface,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            text,
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onInverseSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ],
  );
}

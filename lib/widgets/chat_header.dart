import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import 'chat_controls.dart';
import 'user_avatar.dart';

class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.avatarUrl,
    required this.onProfile,
    required this.onCall,
    required this.menu,
  });
  final String title, subtitle;
  final String? avatarUrl;
  final VoidCallback onProfile;
  final ValueChanged<ChatAction> onCall;
  final Widget menu;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 360;
        final profile = AnimatedTap(
          onTap: onProfile,
          borderRadius: BorderRadius.circular(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 2 : 6,
                vertical: 5,
              ),
              child: Row(
                children: [
                  UserAvatar(
                    name: title,
                    imageUrl: avatarUrl,
                    size: compact ? 32 : 38,
                  ),
                  SizedBox(width: compact ? 6 : 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in const [
              ChatAction.audioCall,
              ChatAction.videoCall,
            ])
              IconButton(
                tooltip: action.label(context),
                onPressed: () => onCall(action),
                icon: Icon(action.icon, size: 21),
              ),
            menu,
          ],
        );
        // Reserve four full tap targets and enough space for the contact.
        if (box.maxWidth <
            4 * kMinInteractiveDimension +
                44 +
                MediaQuery.textScalerOf(context).scale(92)) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const BackButton(),
                  Expanded(child: profile),
                ],
              ),
              Align(alignment: Alignment.centerRight, child: actions),
            ],
          );
        }
        return Row(
          children: [
            const BackButton(),
            Expanded(child: profile),
            actions,
          ],
        );
      },
    );
  }
}

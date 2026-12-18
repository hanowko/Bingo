import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';

enum ChatAction {
  gallery(Icons.photo_library_outlined),
  camera(Icons.photo_camera_outlined),
  file(Icons.insert_drive_file_outlined),
  contact(Icons.person_outline_rounded),
  location(Icons.location_on_outlined),
  poll(Icons.poll_outlined),
  audioCall(Icons.call_outlined),
  videoCall(Icons.videocam_outlined),
  forward(Icons.forward_rounded),
  pin(Icons.push_pin_outlined),
  edit(Icons.edit_outlined),
  delete(Icons.delete_outline_rounded);

  const ChatAction(this.icon);
  final IconData icon;
  String label(BuildContext context) =>
      AppLocalizations.of(context).text('chat_$name');
}

Future<ChatAction?> showAttachments(BuildContext context) =>
    showModalBottomSheet<ChatAction>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 22),
          child: Column(
            children: [
              Text(
                AppLocalizations.of(c).text('chatAttach'),
                style: Theme.of(c).textTheme.titleMedium,
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (_, box) {
                  final width = box.maxWidth / (box.maxWidth < 300 ? 2 : 3);
                  return Wrap(
                    runSpacing: 18,
                    children: [
                      for (final action in const [
                        ChatAction.gallery,
                        ChatAction.camera,
                        ChatAction.file,
                        ChatAction.contact,
                        ChatAction.location,
                        ChatAction.poll,
                      ])
                        SizedBox(
                          width: width,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.pop(c, action),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 27,
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                    child: Icon(
                                      action.icon,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimary,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    action.label(c),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(c).textTheme.labelLarge,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );

class ChatSendControl extends StatefulWidget {
  const ChatSendControl({
    super.key,
    required this.draft,
    required this.busy,
    required this.onSend,
  });
  final TextEditingController draft;
  final bool busy;
  final VoidCallback onSend;

  @override
  State<ChatSendControl> createState() => _ChatSendControlState();
}

class _ChatSendControlState extends State<ChatSendControl> {
  bool _video = false, _preview = false;
  void _stop() {
    if (_preview) setState(() => _preview = false);
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.draft,
        builder: (context, value, _) {
          final t = AppLocalizations.of(context).text;
          final send = value.text.trim().isNotEmpty;
          final label = t(
            send
                ? 'sendChat'
                : _video
                ? 'chatVideo'
                : 'chatVoice',
          );
          return GestureDetector(
            onLongPressStart: send || widget.busy
                ? null
                : (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _preview = true);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(t('chatPreview')),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                  },
            onLongPressEnd: (_) => _stop(),
            onLongPressCancel: _stop,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (_preview)
                  SizedBox.square(
                    dimension: 48,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                AnimatedScale(
                  scale: _preview ? 0.81 : 1,
                  duration: const Duration(milliseconds: 160),
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    child: IconButton(
                      tooltip: send ? label : null,
                      onPressed: widget.busy
                          ? null
                          : send
                          ? widget.onSend
                          : () {
                              setState(() => _video = !_video);
                              HapticFeedback.selectionClick();
                            },
                      color: Theme.of(context).colorScheme.onPrimary,
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 190),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: widget.busy
                            ? SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimary,
                                ),
                              )
                            : Icon(
                                send
                                    ? Icons.send_rounded
                                    : _video
                                    ? Icons.videocam_rounded
                                    : Icons.mic_rounded,
                                key: ValueKey(label),
                                semanticLabel: label,
                                size: 23,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
}

class ReplySwipe extends StatefulWidget {
  const ReplySwipe({
    super.key,
    required this.child,
    required this.onReply,
    required this.animate,
  });
  final Widget child;
  final VoidCallback onReply;
  final bool animate;

  @override
  State<ReplySwipe> createState() => _ReplySwipeState();
}

class _ReplySwipeState extends State<ReplySwipe> {
  double _distance = 0;
  bool _dragging = false;
  void _finish(bool accept) {
    final reply = accept && _distance >= 52;
    setState(() {
      _dragging = false;
      _distance = 0;
    });
    if (reply) widget.onReply();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: widget.animate ? 0.0 : 1.0, end: 1.0),
    duration: const Duration(milliseconds: 205),
    curve: Curves.easeOutCubic,
    builder: (_, v, child) => Opacity(
      opacity: v,
      child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: child),
    ),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _dragging = true,
      onHorizontalDragUpdate: (d) {
        final next = (_distance - d.delta.dx).clamp(0.0, 72.0);
        if (next >= 52 && _distance < 52) HapticFeedback.selectionClick();
        setState(() => _distance = next);
      },
      onHorizontalDragCancel: () => _finish(false),
      onHorizontalDragEnd: (_) => _finish(true),
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          if (_distance > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Opacity(
                opacity: (_distance / 52).clamp(0.0, 1.0),
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Icon(
                    Icons.reply_rounded,
                    size: 21,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          AnimatedContainer(
            duration: _dragging
                ? Duration.zero
                : const Duration(milliseconds: 150),
            transform: Matrix4.translationValues(-_distance, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    ),
  );
}

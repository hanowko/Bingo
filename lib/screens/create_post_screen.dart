import '../widgets/bingo_ui.dart';
import '../core/theme/app_colors.dart';

import 'package:flutter/material.dart';

import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({
    super.key,
    required this.publish,
    this.initialText = '',
    required this.onDraft,
  });
  final Future<void> Function(String) publish;
  final String initialText;
  final ValueChanged<String> onDraft;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  AppLocalizations get _l10n => AppLocalizations.of(context);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark ? AppColors.darkBackground : AppColors.lightBackground;

  Color get _primaryText => _isDark ? AppColors.darkText : AppColors.darkBorder;

  Color get _secondaryText =>
      _isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(text: widget.initialText);
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();

    super.dispose();
  }

  bool _sending = false;
  bool _failed = false;
  bool _confirming = false;

  Future<void> _back() async {
    if (_sending || _confirming) return;
    if (_controller.text.trim().isNotEmpty) {
      _confirming = true;
      final keep = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(c.words('Сохранить черновик?', 'Keep this draft?')),
          content: Text(
            c.words(
              'Текст будет доступен до выхода из аккаунта или закрытия приложения.',
              'The draft stays available until you sign out or close the app.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(c.words('Продолжить писать', 'Keep editing')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.words('Удалить', 'Discard')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.words('Сохранить', 'Save')),
            ),
          ],
        ),
      );
      _confirming = false;
      if (!mounted || keep == null) return;
      widget.onDraft(keep ? _controller.text : '');
    } else {
      widget.onDraft('');
    }
    Navigator.pop(context);
  }

  Future<void> _publish() async {
    final value = _controller.text.trim();
    if (_sending || value.isEmpty) return;
    if (value.length > 10000) {
      bingoNotice(context, _l10n.text('postTooLong'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _failed = false;
    });
    try {
      await widget.publish(value);
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _failed = true;
        });
      }
      return;
    }
    if (!mounted) return;
    widget.onDraft('');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: _background,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: responsive.s(24),
              vertical: responsive.s(9),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    BackButton(onPressed: _back),
                    Expanded(
                      child: Text(
                        _l10n.text('createPostPageTitle'),
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: _primaryText,
                        ),
                      ),
                    ),
                  ],
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      children: [
                        const SizedBox(height: 18),
                        TextField(
                          controller: _controller,
                          readOnly: _sending,
                          onChanged: (_) {
                            if (_failed) setState(() => _failed = false);
                          },
                          maxLength: 10000,
                          focusNode: _focusNode,
                          autofocus: true,
                          minLines: 5,
                          maxLines: 12,
                          textCapitalization: TextCapitalization.sentences,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: responsive.s(14),
                            height: 1.5,
                            color: _primaryText,
                          ),
                          decoration: InputDecoration(
                            hintText: _l10n.text('createPostPageHint'),
                            hintStyle: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: responsive.s(14),
                              color: _secondaryText,
                            ),
                            filled: true,
                            fillColor: Theme.of(context).colorScheme.surface,
                          ),
                        ),

                        SizedBox(height: responsive.s(13)),

                        if (_failed)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _l10n.text('publishFailed'),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                SizedBox(
                  width: double.infinity,
                  height: responsive.s(56),
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (_, v, _) => FilledButton(
                      onPressed: _sending || v.text.trim().isEmpty
                          ? null
                          : _publish,
                      child: Text(
                        _sending
                            ? context.words('Отправка…', 'Publishing…')
                            : _failed
                            ? context.words('Повторить', 'Retry')
                            : _l10n.text('createPostPagePublish'),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: responsive.s(8)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

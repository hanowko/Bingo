import '../widgets/bingo_ui.dart';
import '../core/theme/app_colors.dart';

import 'package:flutter/material.dart';

import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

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

    _controller = TextEditingController();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();

    super.dispose();
  }

  void _back() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).maybePop();
  }

  void _publish() {
    final value = _controller.text.trim();

    if (value.isEmpty) return;
    if (value.length > 10000) {
      bingoNotice(context, _l10n.text('postTooLong'));
      return;
    }

    FocusScope.of(context).unfocus();

    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    return Scaffold(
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

                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => unavailable(context),
                          icon: const Icon(Icons.add_photo_alternate_outlined),
                          label: Text(_l10n.text('createPostPagePhoto')),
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
                    onPressed: v.text.trim().isEmpty ? null : _publish,
                    child: Text(_l10n.text('createPostPagePublish')),
                  ),
                ),
              ),

              SizedBox(height: responsive.s(8)),
            ],
          ),
        ),
      ),
    );
  }
}

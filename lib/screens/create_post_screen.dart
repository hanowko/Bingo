import '../widgets/bingo_ui.dart';
import '../core/theme/app_colors.dart';

import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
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
      _isDark ? AppColors.darkBackground : AppColors.lightSurface;

  Color get _primaryText => _isDark ? AppColors.darkText : AppColors.darkBorder;

  Color get _secondaryText =>
      _isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  Color get _fieldBackground =>
      _isDark ? AppColors.darkField : AppColors.lightField;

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
              Align(
                alignment: Alignment.centerLeft,
                child: AnimatedTap(
                  onTap: _back,
                  borderRadius: BorderRadius.circular(40),
                  child: Container(
                    height: responsive.s(40),
                    padding: EdgeInsets.symmetric(horizontal: responsive.s(13)),
                    decoration: BoxDecoration(
                      color: _fieldBackground,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: responsive.s(16),
                          color: _primaryText,
                        ),
                        SizedBox(width: responsive.s(5)),
                        Text(
                          _l10n.text('back'),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: responsive.s(14),
                            fontWeight: FontWeight.w500,
                            color: _primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              SizedBox(height: responsive.s(25)),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _l10n.text('createPostPageTitle'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: responsive.s(27),
                    fontWeight: FontWeight.w800,
                    color: _primaryText,
                  ),
                ),
              ),

              SizedBox(height: responsive.s(10)),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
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
                          fillColor: _fieldBackground,
                          contentPadding: EdgeInsets.all(responsive.s(17)),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              responsive.s(20),
                            ),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              responsive.s(20),
                            ),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              responsive.s(20),
                            ),
                            borderSide: BorderSide(
                              color: _secondaryText.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: responsive.s(13)),

                      Row(
                        children: [
                          AnimatedTap(
                            onTap: () => unavailable(context),
                            borderRadius: BorderRadius.circular(30),
                            child: Container(
                              height: responsive.s(43),
                              padding: EdgeInsets.symmetric(
                                horizontal: responsive.s(15),
                              ),
                              decoration: BoxDecoration(
                                color: _fieldBackground,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.image_outlined,
                                    size: responsive.s(19),
                                    color: _primaryText,
                                  ),
                                  SizedBox(width: responsive.s(7)),
                                  Text(
                                    _l10n.text('createPostPagePhoto'),
                                    style: TextStyle(
                                      fontFamily: 'Montserrat',
                                      color: _primaryText,
                                      fontSize: responsive.s(11),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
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

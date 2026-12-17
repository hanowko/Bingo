import '../core/theme/app_colors.dart';

import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../widgets/inline_field_message.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  bool _showPhotoMessage = false;

  AppLocalizations get _l10n => AppLocalizations.of(context);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark ? AppColors.darkBackground : AppColors.lightSurface;

  Color get _primaryText => _isDark ? AppColors.darkText : AppColors.darkBorder;

  Color get _secondaryText =>
      _isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  Color get _fieldBackground =>
      _isDark ? AppColors.darkField : AppColors.lightField;

  Color get _buttonBackground =>
      _isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

  Color get _buttonText =>
      _isDark ? AppColors.darkOnPrimary : AppColors.lightSurface;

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_l10n.text('postTooLong'))),
      );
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
                            onTap: () {
                              setState(() {
                                _showPhotoMessage = true;
                              });
                            },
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

                      if (_showPhotoMessage)
                        InlineFieldMessage(
                          helper: _l10n.text('createPostPagePhotoUnavailable'),
                        ),
                    ],
                  ),
                ),
              ),

              SizedBox(
                width: double.infinity,
                height: responsive.s(56),
                child: AnimatedTap(
                  onTap: _publish,
                  borderRadius: BorderRadius.circular(40),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _buttonBackground,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: Text(
                      _l10n.text('createPostPagePublish'),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: responsive.s(15),
                        fontWeight: FontWeight.w700,
                        color: _buttonText,
                      ),
                    ),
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

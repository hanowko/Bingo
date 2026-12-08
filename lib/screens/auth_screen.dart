
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../widgets/inline_field_message.dart';
import 'forgot_password_screen.dart';
import 'registration_screen.dart';

class AuthScreen extends StatefulWidget {
  final bool isDark;

  const AuthScreen({
    super.key,
    required this.isDark,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _loginController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final FocusNode _loginFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _passwordStep = false;
  bool _passwordVisible = false;
  bool _isLoading = false;

  String? _loginError;
  String? _passwordError;

  Timer? _errorTimer;

  String _displayName(String friendLabel) {
    var login = _loginController.text.trim();

    if (login.contains('@')) {
      login = login.split('@').first;
    } else if (RegExp(r'^[+\d\s()-]+$').hasMatch(login)) {
      return friendLabel;
    }

    if (login.isEmpty) return friendLabel;

    return login[0].toUpperCase() + login.substring(1);
  }

  bool get _isEnglish =>
      Localizations.localeOf(context).languageCode == 'en';

  String _errorText(ApiException error) =>
      ApiService.errorMessage(
        error,
        english: _isEnglish,
      );

  @override
  void dispose() {
    _errorTimer?.cancel();
    _loginController.dispose();
    _passwordController.dispose();
    _loginFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _setFieldError({
    required bool loginField,
    required String message,
  }) {
    _errorTimer?.cancel();

    setState(() {
      if (loginField) {
        _loginError = message;
      } else {
        _passwordError = message;
      }
    });

    _errorTimer = Timer(
      const Duration(seconds: 5),
      () {
        if (!mounted) return;

        setState(() {
          if (loginField) {
            _loginError = null;
          } else {
            _passwordError = null;
          }
        });
      },
    );
  }

  void _clearFieldError({
    required bool loginField,
  }) {
    final hasError = loginField
        ? _loginError != null
        : _passwordError != null;

    if (!hasError) return;

    _errorTimer?.cancel();

    setState(() {
      if (loginField) {
        _loginError = null;
      } else {
        _passwordError = null;
      }
    });
  }

  bool _validateLoginIdentifier(
    AppLocalizations l10n,
  ) {
    final value = _loginController.text.trim();

    if (value.isEmpty) {
      _setFieldError(
        loginField: true,
        message: l10n.text('authIdentifierRequired'),
      );
      return false;
    }

    if (value.contains('@')) {
      final emailPattern =
          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

      if (!emailPattern.hasMatch(value)) {
        _setFieldError(
          loginField: true,
          message: l10n.text('authEmailInvalid'),
        );
        return false;
      }
    } else if (RegExp(r'^[+\d\s()-]+$').hasMatch(value)) {
      final normalized =
          value.replaceAll(RegExp(r'[\s()-]'), '');

      if (!RegExp(r'^\+[1-9]\d{7,14}$')
          .hasMatch(normalized)) {
        _setFieldError(
          loginField: true,
          message: _isEnglish
              ? 'Enter the phone number with + and country code.'
              : 'Введите номер с + и кодом страны.',
        );
        return false;
      }
    } else if (value.length < 3) {
      _setFieldError(
        loginField: true,
        message: l10n.text('authNicknameInvalid'),
      );
      return false;
    }

    return true;
  }

  void _continueToPassword() {
    final l10n = AppLocalizations.of(context);

    if (!_validateLoginIdentifier(l10n)) return;

    FocusScope.of(context).unfocus();
    _errorTimer?.cancel();

    setState(() {
      _passwordStep = true;
      _loginError = null;
      _passwordError = null;
    });
  }

  Future<void> _finishLogin() async {
    final l10n = AppLocalizations.of(context);

    if (_isLoading) return;

    if (_passwordController.text.isEmpty) {
      _setFieldError(
        loginField: false,
        message: l10n.text('authPasswordRequired'),
      );
      return;
    }

    if (!_validateLoginIdentifier(l10n)) return;

    FocusScope.of(context).unfocus();
    _errorTimer?.cancel();

    setState(() {
      _isLoading = true;
      _passwordError = null;
    });

    try {
      await ApiService.login(
        identifier: _loginController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      setState(() {
        _passwordError = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEnglish
                ? 'Login successful!'
                : 'Вход выполнен успешно!',
          ),
        ),
      );

    } on ApiException catch (error) {
      if (!mounted) return;

      _setFieldError(
        loginField: false,
        message: _errorText(error),
      );
    } catch (_) {
      if (!mounted) return;

      _setFieldError(
        loginField: false,
        message: _isEnglish
            ? 'Could not sign in. Try again.'
            : 'Не удалось выполнить вход. Попробуйте ещё раз.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _back() {
    FocusScope.of(context).unfocus();
    _errorTimer?.cancel();

    if (_passwordStep) {
      setState(() {
        _passwordStep = false;
        _passwordController.clear();
        _passwordVisible = false;
        _passwordError = null;
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _openForgotPassword() {
    FocusScope.of(context).unfocus();

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration:
            const Duration(milliseconds: 280),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return ForgotPasswordScreen(
            isDark: widget.isDark,
          );
        },
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _openRegistration() {
    FocusScope.of(context).unfocus();

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration:
            const Duration(milliseconds: 300),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return RegistrationScreen(
            isDark: widget.isDark,
          );
        },
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = widget.isDark;

    final background = isDark
        ? const Color(0xFF050505)
        : Colors.white;

    final primaryText = isDark
        ? const Color(0xFFF5F5F5)
        : const Color(0xFF29292E);

    final secondaryText = isDark
        ? const Color(0xFFAAAAAF)
        : const Color(0xFF777780);

    final fieldBackground = isDark
        ? const Color(0xFF202023)
        : const Color(0xFFF0EFF4);

    final buttonBackground = isDark
        ? const Color(0xFFF3F3F5)
        : const Color(0xFF303036);

    final buttonText = isDark
        ? const Color(0xFF252529)
        : Colors.white;

    final borderColor = isDark
        ? const Color(0xFF55555A)
        : const Color(0xFF777780);

    return Scaffold(
      backgroundColor: background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final media = MediaQuery.of(context);

            final keyboardHeight =
                media.viewInsets.bottom;

            final keyboardOpen = keyboardHeight > 0;
            final compact = constraints.maxHeight < 650;

            final buttonHeight = compact ? 54.0 : 56.0;
            final fieldHeight = compact ? 58.0 : 62.0;
            final titleSize = compact ? 27.0 : 30.0;
            final gap = compact ? 9.0 : 15.0;

            final bottomKeyboardSpace = keyboardOpen
                ? (keyboardHeight -
                        media.viewPadding.bottom)
                    .clamp(
                      0.0,
                      constraints.maxHeight * 0.65,
                    )
                    .toDouble()
                : 0.0;

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 24,
                vertical: compact ? 6 : 10,
              ),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedTap(
                      borderRadius:
                          BorderRadius.circular(40),
                      onTap: _back,
                      child: Container(
                        height: 40,
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 13,
                        ),
                        decoration: BoxDecoration(
                          color: fieldBackground,
                          borderRadius:
                              BorderRadius.circular(40),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: primaryText,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              l10n.text('back'),
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Expanded(
                    flex: keyboardOpen ? 2 : 5,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: keyboardOpen ? 0 : 5,
                      ),
                      child: AnimatedSwitcher(
                        duration:
                            const Duration(milliseconds: 350),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (
                          child,
                          animation,
                        ) {
                          return FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 0.9,
                                end: 1,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: Image.asset(
                          _passwordStep
                              ? 'assets/images/maskots/maskot_3.png'
                              : 'assets/images/maskots/maskot_2.png',
                          key: ValueKey(_passwordStep),
                          fit: BoxFit.contain,
                          errorBuilder: (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return Icon(
                              Icons.chat_bubble_rounded,
                              key: ValueKey(
                                'auth_fallback_$_passwordStep',
                              ),
                              color: primaryText,
                              size: 70,
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  AnimatedSwitcher(
                    duration:
                        const Duration(milliseconds: 220),
                    child: Text(
                      l10n.text('authTitle'),
                      key: ValueKey(
                        l10n.text('authTitle'),
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: titleSize,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                    ),
                  ),

                  SizedBox(height: gap),

                  AnimatedSwitcher(
                    duration:
                        const Duration(milliseconds: 230),
                    child: Text(
                      _passwordStep
                          ? l10n.text(
                              'authWelcomeName',
                              args: {
                                'name': _displayName(
                                  l10n.text('authFriend'),
                                ),
                              },
                            )
                          : l10n.text('authWelcomeBack'),
                      key: ValueKey(
                        _passwordStep
                            ? _displayName(
                                l10n.text('authFriend'),
                              )
                            : 'welcome',
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: _passwordStep ? 16 : 17,
                        fontWeight: FontWeight.w500,
                        color: secondaryText,
                        height: 1.5,
                      ),
                    ),
                  ),

                  if (_passwordStep) ...[
                    const SizedBox(height: 7),
                    Text(
                      l10n.text('authEnterPassword'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: compact ? 13 : 14,
                        color: secondaryText,
                      ),
                    ),
                  ],

                  SizedBox(
                    height: keyboardOpen
                        ? 10
                        : (compact ? 20 : 28),
                  ),

                  AnimatedSwitcher(
                    duration:
                        const Duration(milliseconds: 250),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (
                      child,
                      animation,
                    ) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.035, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: !_passwordStep
                        ? _AuthInputField(
                            key: const ValueKey('login_field'),
                            height: fieldHeight,
                            controller: _loginController,
                            focusNode: _loginFocusNode,
                            hint: l10n.text('authIdentifierHint'),
                            icon: Icons.person_outline_rounded,
                            background: fieldBackground,
                            textColor: primaryText,
                            hintColor: secondaryText,
                            keyboardType: TextInputType.text,
                            onChanged: (_) {
                              _clearFieldError(
                                loginField: true,
                              );
                            },
                            onSubmitted: (_) {
                              _continueToPassword();
                            },
                          )
                        : _AuthInputField(
                            key: const ValueKey('password_field'),
                            height: fieldHeight,
                            controller: _passwordController,
                            focusNode: _passwordFocusNode,
                            hint: l10n.text('authPasswordHint'),
                            icon: Icons.lock_outline_rounded,
                            background: fieldBackground,
                            textColor: primaryText,
                            hintColor: secondaryText,
                            obscureText: !_passwordVisible,
                            keyboardType:
                                TextInputType.visiblePassword,
                            onChanged: (_) {
                              _clearFieldError(
                                loginField: false,
                              );
                            },
                            onSubmitted: (_) {
                              _finishLogin();
                            },
                            suffix: IconButton(
                              onPressed: () {
                                setState(() {
                                  _passwordVisible =
                                      !_passwordVisible;
                                });
                              },
                              icon: Icon(
                                _passwordVisible
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                color: secondaryText,
                                size: 21,
                              ),
                            ),
                          ),
                  ),

                  InlineFieldMessage(
                    helper: _passwordStep
                        ? l10n.text('authPasswordHelper')
                        : l10n.text('authIdentifierHelper'),
                    error: _passwordStep
                        ? _passwordError
                        : _loginError,
                    fontSize: compact ? 12 : 13,
                  ),

                  if (_passwordStep) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: AnimatedTap(
                        borderRadius:
                            BorderRadius.circular(20),
                        pressedScale: 0.98,
                        onTap: _openForgotPassword,
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: Text(
                            l10n.text('authForgotPassword'),
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                              decoration:
                                  TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],

                  if (keyboardOpen) ...[
                    SizedBox(height: bottomKeyboardSpace),
                  ] else ...[
                    const Spacer(),

                    AnimatedTap(
                      borderRadius:
                          BorderRadius.circular(50),
                      onTap: _isLoading
                          ? () {}
                          : (_passwordStep
                              ? _finishLogin
                              : _continueToPassword),
                      child: Container(
                        width: double.infinity,
                        height: buttonHeight,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: buttonBackground,
                          borderRadius:
                              BorderRadius.circular(50),
                        ),
                        child: _isLoading
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: buttonText,
                                ),
                              )
                            : AnimatedSwitcher(
                                duration: const Duration(
                                  milliseconds: 200,
                                ),
                                child: Text(
                                  _passwordStep
                                      ? l10n.text('authFinish')
                                      : l10n.text('authContinue'),
                                  key: ValueKey(_passwordStep),
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: compact ? 17 : 18,
                                    fontWeight: FontWeight.w700,
                                    color: buttonText,
                                  ),
                                ),
                              ),
                      ),
                    ),

                    SizedBox(height: compact ? 12 : 17),

                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: borderColor.withOpacity(0.55),
                            thickness: 1,
                          ),
                        ),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          child: Text(
                            l10n.text('or'),
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: secondaryText,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            color: borderColor.withOpacity(0.55),
                            thickness: 1,
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: compact ? 12 : 17),

                    AnimatedTap(
                      borderRadius:
                          BorderRadius.circular(50),
                      onTap: _openRegistration,
                      child: Container(
                        width: double.infinity,
                        height: buttonHeight,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: background,
                          borderRadius:
                              BorderRadius.circular(50),
                          border: Border.all(
                            color: borderColor,
                            width: 1.3,
                          ),
                        ),
                        child: Text(
                          l10n.text('signUp'),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: compact ? 15 : 17,
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: compact ? 8 : 12),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AuthInputField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final IconData icon;
  final Color background;
  final Color textColor;
  final Color hintColor;
  final double height;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const _AuthInputField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.icon,
    required this.background,
    required this.textColor,
    required this.hintColor,
    required this.height,
    required this.keyboardType,
    this.obscureText = false,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(
        horizontal: 19,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 25,
            color: textColor,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              obscureText: obscureText,
              keyboardType: keyboardType,
              textInputAction: TextInputAction.done,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 15,
                color: textColor,
              ),
              cursorColor: textColor,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 14,
                  color: hintColor,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                isDense: true,
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (suffix != null) suffix!,
        ],
      ),
    );
  }
}

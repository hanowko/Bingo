import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/animated_tap.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../widgets/inline_field_message.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final bool isDark;

  const ForgotPasswordScreen({
    super.key,
    required this.isDark,
  });

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final TextEditingController _contactController =
      TextEditingController();

  final TextEditingController _codeController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final TextEditingController _repeatPasswordController =
      TextEditingController();

  final FocusNode _contactFocus = FocusNode();
  final FocusNode _codeFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _repeatPasswordFocus = FocusNode();

  // 0 — контакт
  // 1 — код
  // 2 — новый пароль
  int _currentStep = 0;

  bool _passwordVisible = false;
  bool _repeatPasswordVisible = false;
  bool _isLoading = false;

  String? _fieldError;
  String? _verificationToken;

  Timer? _errorTimer;

  bool get _isEnglish =>
      Localizations.localeOf(context).languageCode == 'en';

  String _errorText(ApiException error) {
    return ApiService.errorMessage(
      error,
      english: _isEnglish,
    );
  }

  @override
  void dispose() {
    _errorTimer?.cancel();

    _contactController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _repeatPasswordController.dispose();

    _contactFocus.dispose();
    _codeFocus.dispose();
    _passwordFocus.dispose();
    _repeatPasswordFocus.dispose();

    super.dispose();
  }

  void _setError(String message) {
    _errorTimer?.cancel();

    setState(() {
      _fieldError = message;
    });

    _errorTimer = Timer(
      const Duration(seconds: 5),
      () {
        if (!mounted) return;

        setState(() {
          _fieldError = null;
        });
      },
    );
  }

  void _clearError() {
    if (_fieldError == null) return;

    _errorTimer?.cancel();

    setState(() {
      _fieldError = null;
    });
  }

  bool _validateContact(AppLocalizations l10n) {
    final value = _contactController.text.trim();

    if (value.isEmpty) {
      _setError(l10n.text('resetContactRequired'));
      return false;
    }

    if (value.contains('@')) {
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
          .hasMatch(value)) {
        _setError(l10n.text('resetEmailInvalid'));
        return false;
      }
    } else {
      final normalized =
          value.replaceAll(RegExp(r'[\s()-]'), '');

      if (!RegExp(r'^\+[1-9]\d{7,14}$')
          .hasMatch(normalized)) {
        _setError(
          _isEnglish
              ? 'Enter a phone number with + and country code.'
              : 'Введите номер телефона с + и кодом страны.',
        );
        return false;
      }
    }

    return true;
  }

  Future<void> _nextStep() async {
    if (_isLoading) return;

    final l10n = AppLocalizations.of(context);

    // Этап 1. Запрос кода.
    if (_currentStep == 0) {
      if (!_validateContact(l10n)) return;

      FocusScope.of(context).unfocus();
      _errorTimer?.cancel();

      setState(() {
        _isLoading = true;
        _fieldError = null;
      });

      try {
        await ApiService.startPasswordReset(
          contact: _contactController.text.trim(),
        );

        if (!mounted) return;

        setState(() {
          _currentStep = 1;
          _fieldError = null;
        });
      } on ApiException catch (error) {
        if (!mounted) return;

        _setError(_errorText(error));
      } catch (_) {
        if (!mounted) return;

        _setError(
          _isEnglish
              ? 'Could not send the confirmation code.'
              : 'Не удалось отправить код подтверждения.',
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }

      return;
    }

    // Этап 2. Проверка кода.
    if (_currentStep == 1) {
      final code = _codeController.text.trim();

      if (!RegExp(r'^\d{6}$').hasMatch(code)) {
        _setError(l10n.text('resetCodeInvalid'));
        return;
      }

      FocusScope.of(context).unfocus();
      _errorTimer?.cancel();

      setState(() {
        _isLoading = true;
        _fieldError = null;
      });

      try {
        final token = await ApiService.verifyPasswordReset(
          contact: _contactController.text.trim(),
          code: code,
        );

        if (!mounted) return;

        setState(() {
          _verificationToken = token;
          _currentStep = 2;
          _fieldError = null;
        });
      } on ApiException catch (error) {
        if (!mounted) return;

        _setError(_errorText(error));
      } catch (_) {
        if (!mounted) return;

        _setError(
          _isEnglish
              ? 'Could not verify the code.'
              : 'Не удалось проверить код.',
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }

      return;
    }

    // Этап 3. Сохранение нового пароля.
    if (_currentStep == 2) {
      final password = _passwordController.text;

      if (password.length < 8) {
        _setError(l10n.text('resetPasswordTooShort'));
        return;
      }

      if (password != _repeatPasswordController.text) {
        _setError(l10n.text('resetPasswordsMismatch'));
        return;
      }

      if (_verificationToken == null) {
        _setError(
          _isEnglish
              ? 'Verify the confirmation code first.'
              : 'Сначала подтверди код.',
        );
        return;
      }

      FocusScope.of(context).unfocus();
      _errorTimer?.cancel();

      setState(() {
        _isLoading = true;
        _fieldError = null;
      });

      try {
        await ApiService.completePasswordReset(
          verificationToken: _verificationToken!,
          password: password,
        );

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEnglish
                  ? 'Your password has been changed.'
                  : 'Пароль успешно изменён.',
            ),
          ),
        );

        Navigator.of(context).pop();
      } on ApiException catch (error) {
        if (!mounted) return;

        _setError(_errorText(error));
      } catch (_) {
        if (!mounted) return;

        _setError(
          _isEnglish
              ? 'Could not change the password.'
              : 'Не удалось изменить пароль.',
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  void _back() {
    FocusScope.of(context).unfocus();
    _errorTimer?.cancel();

    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
        _fieldError = null;

        if (_currentStep < 2) {
          _verificationToken = null;
        }
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  String _maskedContact(String contact) {
    final value = contact.trim();

    if (value.contains('@')) {
      final parts = value.split('@');

      if (parts.length != 2 || parts[1].isEmpty) {
        return '***';
      }

      final local = parts[0];
      final visible = local.isEmpty ? '' : local[0];

      return '$visible***@${parts[1]}';
    }

    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.length < 4) return '***';

    final prefix = value.startsWith('+') && digits.isNotEmpty
        ? '+${digits[0]}'
        : '';

    return '$prefix *** *** **${digits.substring(digits.length - 2)}';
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

    final title = l10n.text('resetTitle');

    final subtitle = _currentStep == 0
        ? l10n.text('resetContactSubtitle')
        : _currentStep == 1
            ? l10n.text('resetCodeSubtitle')
            : l10n.text('resetPasswordSubtitle');

    return Scaffold(
      backgroundColor: background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final media = MediaQuery.of(context);

            final keyboardHeight = media.viewInsets.bottom;
            final keyboardOpen = keyboardHeight > 0;
            final compact = constraints.maxHeight < 700;

            final buttonHeight = compact ? 54.0 : 58.0;
            final fieldHeight = compact ? 58.0 : 64.0;

            final bottomKeyboardSpace = keyboardOpen
                ? (keyboardHeight - media.viewPadding.bottom)
                    .clamp(
                      0.0,
                      constraints.maxHeight * 0.65,
                    )
                    .toDouble()
                : 0.0;

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: constraints.maxWidth >= 600
                    ? 48
                    : 24,
                vertical: compact ? 6 : 10,
              ),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedTap(
                      borderRadius: BorderRadius.circular(40),
                      onTap: _back,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                        ),
                        decoration: BoxDecoration(
                          color: fieldBackground,
                          borderRadius: BorderRadius.circular(40),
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
                    flex: keyboardOpen ? 2 : 4,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) {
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
                          'assets/images/maskots/maskot_4.webp',
                          key: ValueKey(
                            'reset-mascot-$_currentStep',
                          ),
                          width: compact ? 190 : 230,
                          height: keyboardOpen
                              ? (compact ? 105 : 125)
                              : (compact ? 175 : 220),
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return Icon(
                              Icons.lock_reset_rounded,
                              size: compact ? 86 : 112,
                              color: primaryText,
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      title,
                      key: ValueKey(title),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: compact ? 26 : 30,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                    ),
                  ),

                  SizedBox(height: compact ? 8 : 12),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      subtitle,
                      key: ValueKey(subtitle),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                        color: secondaryText,
                      ),
                    ),
                  ),

                  SizedBox(height: keyboardOpen ? 12 : 24),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.03, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _buildFields(
                      key: ValueKey(_currentStep),
                      l10n: l10n,
                      fieldHeight: fieldHeight,
                      fieldBackground: fieldBackground,
                      primaryText: primaryText,
                      secondaryText: secondaryText,
                    ),
                  ),

                  InlineFieldMessage(
                    helper: _currentStep == 0
                        ? l10n.text('resetContactHelper')
                        : _currentStep == 1
                            ? _isEnglish
                                ? 'Enter the 6-digit code sent to your email or phone.'
                                : 'Введите код из 6 цифр, отправленный на почту или телефон.'
                            : l10n.text('resetPasswordHelper'),
                    error: _fieldError,
                    fontSize: compact ? 12 : 13,
                    textAlign: TextAlign.center,
                  ),

                  if (_currentStep == 1) ...[
                    const SizedBox(height: 8),
                    Text(
                      _maskedContact(_contactController.text),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        height: 1.4,
                        color: secondaryText,
                      ),
                    ),
                  ],

                  if (keyboardOpen) ...[
                    SizedBox(height: bottomKeyboardSpace),
                  ] else ...[
                    const Spacer(),

                    AnimatedTap(
                      borderRadius: BorderRadius.circular(50),
                      onTap: _isLoading ? () {} : _nextStep,
                      child: Container(
                        width: double.infinity,
                        height: buttonHeight,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: buttonBackground,
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: _isLoading
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: buttonText,
                                ),
                              )
                            : AnimatedSwitcher(
                                duration:
                                    const Duration(milliseconds: 200),
                                child: Text(
                                  _currentStep == 0
                                      ? l10n.text('resetSendCode')
                                      : _currentStep == 1
                                          ? l10n.text('resetVerifyCode')
                                          : l10n.text('resetSavePassword'),
                                  key: ValueKey(_currentStep),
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

                    AnimatedTap(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        Navigator.of(context).maybePop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 9,
                        ),
                        child: Text(
                          l10n.text('resetBackToLogin'),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: secondaryText,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: compact ? 5 : 8),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFields({
    required Key key,
    required AppLocalizations l10n,
    required double fieldHeight,
    required Color fieldBackground,
    required Color primaryText,
    required Color secondaryText,
  }) {
    if (_currentStep == 0) {
      return _ResetInputField(
        key: key,
        controller: _contactController,
        focusNode: _contactFocus,
        height: fieldHeight,
        hint: l10n.text('resetContactHint'),
        icon: Icons.person_outline_rounded,
        background: fieldBackground,
        textColor: primaryText,
        hintColor: secondaryText,
        keyboardType: TextInputType.emailAddress,
        onChanged: (_) => _clearError(),
        onSubmitted: (_) => _nextStep(),
      );
    }

    if (_currentStep == 1) {
      return _ResetInputField(
        key: key,
        controller: _codeController,
        focusNode: _codeFocus,
        height: fieldHeight,
        hint: l10n.text('resetCodeHint'),
        icon: Icons.password_rounded,
        background: fieldBackground,
        textColor: primaryText,
        hintColor: secondaryText,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        onChanged: (_) => _clearError(),
        onSubmitted: (_) => _nextStep(),
      );
    }

    return Column(
      key: key,
      children: [
        _ResetInputField(
          controller: _passwordController,
          focusNode: _passwordFocus,
          height: fieldHeight,
          hint: l10n.text('resetNewPasswordHint'),
          icon: Icons.lock_outline_rounded,
          background: fieldBackground,
          textColor: primaryText,
          hintColor: secondaryText,
          obscureText: !_passwordVisible,
          keyboardType: TextInputType.visiblePassword,
          onChanged: (_) => _clearError(),
          onSubmitted: (_) {
            _repeatPasswordFocus.requestFocus();
          },
          suffix: IconButton(
            onPressed: () {
              setState(() {
                _passwordVisible = !_passwordVisible;
              });
            },
            icon: Icon(
              _passwordVisible
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              color: secondaryText,
            ),
          ),
        ),

        const SizedBox(height: 12),

        _ResetInputField(
          controller: _repeatPasswordController,
          focusNode: _repeatPasswordFocus,
          height: fieldHeight,
          hint: l10n.text('resetRepeatPasswordHint'),
          icon: Icons.lock_outline_rounded,
          background: fieldBackground,
          textColor: primaryText,
          hintColor: secondaryText,
          obscureText: !_repeatPasswordVisible,
          keyboardType: TextInputType.visiblePassword,
          onChanged: (_) => _clearError(),
          onSubmitted: (_) => _nextStep(),
          suffix: IconButton(
            onPressed: () {
              setState(() {
                _repeatPasswordVisible =
                    !_repeatPasswordVisible;
              });
            },
            icon: Icon(
              _repeatPasswordVisible
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              color: secondaryText,
            ),
          ),
        ),
      ],
    );
  }
}

class _ResetInputField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  final double height;

  final String hint;
  final IconData icon;

  final Color background;
  final Color textColor;
  final Color hintColor;

  final TextInputType keyboardType;

  final bool obscureText;
  final Widget? suffix;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  final List<TextInputFormatter>? inputFormatters;

  const _ResetInputField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.height,
    required this.hint,
    required this.icon,
    required this.background,
    required this.textColor,
    required this.hintColor,
    required this.keyboardType,
    this.obscureText = false,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 19),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 24,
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
              inputFormatters: inputFormatters,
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
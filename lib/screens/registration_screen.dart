import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/animated_tap.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../widgets/inline_field_message.dart';

class RegistrationScreen extends StatefulWidget {
  final bool isDark;

  const RegistrationScreen({
    super.key,
    required this.isDark,
  });

  @override
  State<RegistrationScreen> createState() =>
      _RegistrationScreenState();
}

class _RegistrationScreenState
    extends State<RegistrationScreen> {
  final TextEditingController _nicknameController =
      TextEditingController();

  final TextEditingController _contactController =
      TextEditingController();

  final TextEditingController _codeController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final FocusNode _nicknameFocus = FocusNode();
  final FocusNode _contactFocus = FocusNode();
  final FocusNode _codeFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  // 0 — никнейм
  // 1 — почта или телефон
  // 2 — экран подтверждения контакта
  // 3 — ввод кода
  // 4 — пароль
  int _currentStep = 0;

  bool _passwordVisible = false;
  bool _isLoading = false;

  String? _fieldError;
  String? _verificationToken;

  Timer? _errorTimer;

  bool get _isEmail =>
      _contactController.text.trim().contains('@');

  bool get _isEnglish =>
      Localizations.localeOf(context).languageCode == 'en';

  String _errorText(ApiException error) {
    return ApiService.errorMessage(
      error,
      english: _isEnglish,
    );
  }

  int get _activeIndicatorStep {
    if (_currentStep == 0) return 0;
    if (_currentStep == 4) return 2;
    return 1;
  }

  String get _mascotPath {
    switch (_currentStep) {
      case 0:
        return 'assets/images/maskots/maskot_4.png';
      case 1:
        return 'assets/images/maskots/maskot_5.png';
      case 2:
      case 3:
        return 'assets/images/maskots/maskot_6.png';
      default:
        return 'assets/images/maskots/maskot_3.png';
    }
  }

  TextEditingController get _currentController {
    switch (_currentStep) {
      case 0:
        return _nicknameController;
      case 1:
        return _contactController;
      case 3:
        return _codeController;
      default:
        return _passwordController;
    }
  }

  FocusNode get _currentFocus {
    switch (_currentStep) {
      case 0:
        return _nicknameFocus;
      case 1:
        return _contactFocus;
      case 3:
        return _codeFocus;
      default:
        return _passwordFocus;
    }
  }

  @override
  void dispose() {
    _errorTimer?.cancel();

    _nicknameController.dispose();
    _contactController.dispose();
    _codeController.dispose();
    _passwordController.dispose();

    _nicknameFocus.dispose();
    _contactFocus.dispose();
    _codeFocus.dispose();
    _passwordFocus.dispose();

    super.dispose();
  }

  void _setFieldError(String message) {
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

  void _clearFieldError() {
    if (_fieldError == null) return;

    _errorTimer?.cancel();

    setState(() {
      _fieldError = null;
    });
  }

  void _handleContactChanged(String value) {
    _clearFieldError();

    final current = _contactController.text.trimLeft();
    final digitsOnly = current.replaceAll(RegExp(r'\D'), '');

    // Российский номер 79991234567 автоматически становится +79991234567.
    // Дожидаемся 11 цифр, чтобы не испортить email, начинающийся с цифры.
    if (
      !current.contains('@') &&
      !current.startsWith('+') &&
      digitsOnly.length == 11 &&
      digitsOnly.startsWith('7')
    ) {
      final normalized = '+$current';

      _contactController.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(
          offset: normalized.length,
        ),
      );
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

  bool _validateNickname(AppLocalizations l10n) {
    final nickname = _nicknameController.text.trim();

    if (nickname.length < 3 || nickname.length > 32) {
      _setFieldError(
        _isEnglish
            ? 'Nickname must contain 3–32 characters.'
            : 'Никнейм должен содержать от 3 до 32 символов.',
      );
      return false;
    }

    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(nickname)) {
      _setFieldError(
        l10n.text('registrationNicknameInvalidError'),
      );
      return false;
    }

    return true;
  }

  bool _validateContact(AppLocalizations l10n) {
    final value = _contactController.text.trim();

    if (value.isEmpty) {
      _setFieldError(
        l10n.text('registrationContactRequiredError'),
      );
      return false;
    }

    if (_isEmail) {
      final emailPattern =
          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

      if (!emailPattern.hasMatch(value)) {
        _setFieldError(
          l10n.text('registrationEmailInvalidError'),
        );
        return false;
      }
    } else {
      final normalized =
          value.replaceAll(RegExp(r'[\s()-]'), '');

      if (!RegExp(r'^\+[1-9]\d{7,14}$')
          .hasMatch(normalized)) {
        _setFieldError(
          _isEnglish
              ? 'Enter a phone number with + and country code.'
              : 'Введите номер телефона с + и кодом страны.',
        );
        return false;
      }
    }

    return true;
  }

  Future<void> _continueAfterConfirmation() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();
    _errorTimer?.cancel();

    setState(() {
      _isLoading = true;
      _fieldError = null;
    });

    try {
      await ApiService.startRegistration(
        nickname: _nicknameController.text.trim(),
        contact: _contactController.text.trim(),
      );

      if (!mounted) return;

      _codeController.clear();

      setState(() {
        _currentStep = 3;
        _fieldError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      _setFieldError(_errorText(error));
    } catch (_) {
      if (!mounted) return;

      _setFieldError(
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
  }

  Future<void> _nextStep() async {
    if (_isLoading) return;

    final l10n = AppLocalizations.of(context);

    if (_currentStep == 0) {
      if (!_validateNickname(l10n)) return;

      FocusScope.of(context).unfocus();
      _errorTimer?.cancel();

      setState(() {
        _fieldError = null;
        _currentStep = 1;
      });

      return;
    }

    if (_currentStep == 1) {
      if (!_validateContact(l10n)) return;

      FocusScope.of(context).unfocus();
      _errorTimer?.cancel();

      setState(() {
        _fieldError = null;
        _currentStep = 2;
      });

      return;
    }

    if (_currentStep == 3) {
      final code = _codeController.text.trim();

      if (!RegExp(r'^\d{6}$').hasMatch(code)) {
        _setFieldError(
          l10n.text('registrationCodeLengthError'),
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
        final token = await ApiService.verifyRegistration(
          nickname: _nicknameController.text.trim(),
          contact: _contactController.text.trim(),
          code: code,
        );

        if (!mounted) return;

        setState(() {
          _verificationToken = token;
          _fieldError = null;
          _currentStep = 4;
        });
      } on ApiException catch (error) {
        if (!mounted) return;

        _setFieldError(_errorText(error));
      } catch (_) {
        if (!mounted) return;

        _setFieldError(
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

    if (_currentStep == 4) {
      final password = _passwordController.text;

      if (password.length < 8) {
        _setFieldError(
          l10n.text('registrationPasswordTooShort'),
        );
        return;
      }

      if (_verificationToken == null) {
        _setFieldError(
          _isEnglish
              ? 'Confirm your contact first.'
              : 'Сначала подтверди контактные данные.',
        );
        return;
      }

      FocusScope.of(context).unfocus();

      setState(() {
        _isLoading = true;
        _fieldError = null;
      });

      try {
        await ApiService.completeRegistration(
          verificationToken: _verificationToken!,
          password: password,
        );

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEnglish
                  ? 'Account created successfully. You can sign in.'
                  : 'Аккаунт успешно создан. Теперь можно войти.',
            ),
          ),
        );

        Navigator.of(context).pop();
      } on ApiException catch (error) {
        if (!mounted) return;

        _setFieldError(_errorText(error));
      } catch (_) {
        if (!mounted) return;

        _setFieldError(
          _isEnglish
              ? 'Could not create the account.'
              : 'Не удалось создать аккаунт.',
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
        if (_currentStep == 3) {
          _currentStep = 2;
        } else if (_currentStep == 2) {
          _currentStep = 1;
        } else {
          _currentStep--;
        }

        _fieldError = null;
        _passwordVisible = false;

        if (_currentStep < 4) {
          _verificationToken = null;
        }
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _editContact() {
    FocusScope.of(context).unfocus();
    _errorTimer?.cancel();

    setState(() {
      _currentStep = 1;
      _fieldError = null;
      _verificationToken = null;
    });
  }

  String _fieldHint(AppLocalizations l10n) {
    switch (_currentStep) {
      case 0:
        return l10n.text('registrationNicknameHint');
      case 1:
        return l10n.text('registrationContactHint');
      case 3:
        return l10n.text('registrationCodeHint');
      default:
        return l10n.text('registrationPasswordHint');
    }
  }

  String _fieldHelper(AppLocalizations l10n) {
    switch (_currentStep) {
      case 0:
        return l10n.text('registrationNicknameHelper');
      case 1:
        return l10n.text('registrationContactHelper');
      case 3:
        return _isEnglish
            ? 'Enter the 6-digit code sent to your email or phone.'
            : 'Введите 6-значный код, отправленный на вашу почту или телефон.';
      default:
        return l10n.text('registrationPasswordHelper');
    }
  }

  IconData _fieldIcon() {
    switch (_currentStep) {
      case 0:
        return Icons.person_outline_rounded;
      case 1:
        return Icons.alternate_email_rounded;
      case 3:
        return Icons.password_rounded;
      default:
        return Icons.lock_outline_rounded;
    }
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

            final horizontalPadding =
                constraints.maxWidth >= 600 ? 48.0 : 24.0;

            final buttonHeight = compact ? 54.0 : 58.0;
            final fieldHeight = compact ? 58.0 : 66.0;
            final titleSize = compact ? 27.0 : 30.0;
            final titleGap = compact ? 8.0 : 12.0;

            final bottomKeyboardSpace =
                keyboardOpen && _currentStep != 2
                    ? (keyboardHeight - media.viewPadding.bottom)
                        .clamp(
                          0.0,
                          constraints.maxHeight * 0.65,
                        )
                        .toDouble()
                    : 0.0;

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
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

                  SizedBox(height: compact ? 3 : 7),

                  _RegistrationStepIndicator(
                    activeStep: _activeIndicatorStep,
                    primaryColor: primaryText,
                    inactiveColor: fieldBackground,
                    textColor: background,
                    compact: compact,
                  ),

                  Expanded(
                    flex: keyboardOpen ? 2 : 5,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: keyboardOpen ? 0 : 5,
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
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
                          _mascotPath,
                          key: ValueKey(_mascotPath),
                          fit: BoxFit.contain,
                          errorBuilder: (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return Icon(
                              Icons.chat_bubble_rounded,
                              color: primaryText,
                              size: 70,
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      l10n.text('registrationTitle'),
                      key: const ValueKey('registration_main_title'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: titleSize,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                    ),
                  ),

                  SizedBox(height: titleGap),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      _currentStep == 2
                          ? l10n.text('registrationConfirmSubtitle')
                          : _currentStep == 3
                              ? l10n.text('registrationCodeStepSubtitle')
                              : l10n.text('registrationSubtitle'),
                      key: ValueKey(
                        'registration_subtitle_$_currentStep',
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: secondaryText,
                        height: 1.4,
                      ),
                    ),
                  ),

                  SizedBox(
                    height: keyboardOpen
                        ? 10
                        : (compact ? 17 : 25),
                  ),

                  if (_currentStep != 2)
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 230),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, animation) {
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
                      child: _RegistrationInputField(
                        key: ValueKey('field_$_currentStep'),
                        height: fieldHeight,
                        controller: _currentController,
                        focusNode: _currentFocus,
                        hint: _fieldHint(l10n),
                        icon: _fieldIcon(),
                        background: fieldBackground,
                        textColor: primaryText,
                        hintColor: secondaryText,
                        obscureText:
                            _currentStep == 4 && !_passwordVisible,
                        keyboardType: _currentStep == 1
                            ? TextInputType.emailAddress
                            : _currentStep == 3
                                ? TextInputType.number
                                : _currentStep == 4
                                    ? TextInputType.visiblePassword
                                    : TextInputType.text,
                        inputFormatters: _currentStep == 3
                            ? [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ]
                            : null,
                        onChanged: (value) {
                          if (_currentStep == 1) {
                            _handleContactChanged(value);
                          } else {
                            _clearFieldError();
                          }
                        },
                        onSubmitted: (_) {
                          if (_currentStep == 2) {
                            _continueAfterConfirmation();
                          } else {
                            _nextStep();
                          }
                        },
                        suffix: _currentStep == 4
                            ? IconButton(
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
                              )
                            : null,
                      ),
                    ),

                  if (_currentStep != 2)
                    InlineFieldMessage(
                      helper: _fieldHelper(l10n),
                      error: _fieldError,
                      fontSize: compact ? 12 : 13,
                      textAlign: TextAlign.center,
                    ),

                  if (_currentStep == 2) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: fieldBackground,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            _isEmail
                                ? Icons.mark_email_unread_rounded
                                : Icons.send_rounded,
                            color: primaryText,
                            size: 32,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _isEmail
                                ? l10n.text(
                                    'registrationConfirmStopEmail',
                                  )
                                : l10n.text(
                                    'registrationConfirmStopPhone',
                                  ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 15,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _maskedContact(_contactController.text),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: secondaryText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _isEnglish
                                ? _isEmail
                                    ? 'A 6-digit confirmation code will be sent to this email address.'
                                    : 'A Telegram message with a 6-digit confirmation code will be sent to this number.'
                                : _isEmail
                                    ? 'На эту почту будет отправлен код подтверждения из 6 цифр.'
                                    : 'В Telegram на этот номер будет отправлено сообщение с кодом подтверждения из 6 цифр.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 13,
                              height: 1.5,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    AnimatedTap(
                      borderRadius: BorderRadius.circular(30),
                      onTap: _editContact,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        child: Text(
                          l10n.text('registrationChangeContact'),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: secondaryText,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],

                  if (_currentStep == 3) ...[
                    const SizedBox(height: 12),
                    Text(
                      _maskedContact(_contactController.text),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                  ],

                  if (keyboardOpen) ...[
                    if (bottomKeyboardSpace > 0)
                      SizedBox(height: bottomKeyboardSpace),
                  ] else ...[
                    const Spacer(),

                    AnimatedTap(
                      borderRadius: BorderRadius.circular(50),
                      onTap: _isLoading
                          ? () {}
                          : _currentStep == 2
                              ? _continueAfterConfirmation
                              : _nextStep,
                      child: Container(
                        width: double.infinity,
                        height: buttonHeight,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: buttonBackground,
                          borderRadius: BorderRadius.circular(50),
                          boxShadow: [
                            BoxShadow(
                              color: buttonBackground.withValues(
                                alpha: 0.14,
                              ),
                              blurRadius: 16,
                              offset: const Offset(0, 5),
                            ),
                          ],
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
                                  _currentStep == 2
                                      ? l10n.text(
                                          'registrationEnterCode',
                                        )
                                      : _currentStep == 3
                                          ? l10n.text(
                                              'registrationConfirmCode',
                                            )
                                          : _currentStep == 4
                                              ? l10n.text(
                                                  'registrationCreateAccount',
                                                )
                                              : l10n.text('continue'),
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
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 13,
                              color: secondaryText,
                            ),
                            children: [
                              TextSpan(
                                text: l10n.text('alreadyHaveAccount'),
                              ),
                              TextSpan(
                                text: l10n.text('logIn'),
                                style: TextStyle(
                                  color: primaryText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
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
}

class _RegistrationStepIndicator extends StatelessWidget {
  final int activeStep;
  final Color primaryColor;
  final Color inactiveColor;
  final Color textColor;
  final bool compact;

  const _RegistrationStepIndicator({
    required this.activeStep,
    required this.primaryColor,
    required this.inactiveColor,
    required this.textColor,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final circleSize = compact ? 26.0 : 29.0;
    final lineWidth = compact ? 22.0 : 27.0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index.isOdd) {
          return Container(
            width: lineWidth,
            height: 1.5,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: inactiveColor,
          );
        }

        final step = index ~/ 2;
        final active = step <= activeStep;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: circleSize,
          height: circleSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? primaryColor : inactiveColor,
            shape: BoxShape.circle,
          ),
          child: Text(
            '${step + 1}',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: compact ? 12 : 13,
              fontWeight: FontWeight.w700,
              color: active ? textColor : primaryColor,
            ),
          ),
        );
      }),
    );
  }
}

class _RegistrationInputField extends StatelessWidget {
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
  final List<TextInputFormatter>? inputFormatters;

  const _RegistrationInputField({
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
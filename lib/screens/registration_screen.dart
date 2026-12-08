
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/animated_tap.dart';

class RegistrationScreen extends StatefulWidget {
  final bool isDark;
  final bool isEnglish;

  const RegistrationScreen({
    super.key,
    required this.isDark,
    required this.isEnglish,
  });

  @override
  State<RegistrationScreen> createState() =>
      _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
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
  // 2 — информация о подтверждении контакта
  // 3 — ввод кода подтверждения
  // 4 — пароль
  int _currentStep = 0;

  bool _passwordVisible = false;

  bool get _isEmail =>
      _contactController.text.trim().contains('@');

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

  String get _fieldHint {
    if (widget.isEnglish) {
      switch (_currentStep) {
        case 0:
          return 'Nickname';
        case 1:
          return 'Phone or email';
        case 3:
          return '6-digit code';
        default:
          return 'Password';
      }
    }

    switch (_currentStep) {
      case 0:
        return 'Никнейм';
      case 1:
        return 'Почта или номер телефона';
      case 3:
        return 'Код из 6 цифр';
      default:
        return 'Пароль';
    }
  }

  String get _fieldHelper {
    if (widget.isEnglish) {
      switch (_currentStep) {
        case 0:
          return 'Use Latin letters, numbers and _';
        case 1:
          return 'Enter an active email address or phone number';
        case 3:
          return 'Enter the 6-digit confirmation code';
        default:
          return 'Use at least 8 characters';
      }
    }

    switch (_currentStep) {
      case 0:
        return 'Используйте латинские буквы, цифры и _';
      case 1:
        return 'Укажите действующую почту или номер телефона';
      case 3:
        return 'Введите 6-значный код подтверждения';
      default:
        return 'Используйте не менее 8 символов';
    }
  }

  IconData get _fieldIcon {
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
  void dispose() {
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  bool _validateNickname() {
    final nickname = _nicknameController.text.trim();

    if (nickname.length < 3) {
      _showMessage(
        widget.isEnglish
            ? 'Nickname must contain at least 3 characters'
            : 'Никнейм должен содержать минимум 3 символа',
      );
      return false;
    }

    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(nickname)) {
      _showMessage(
        widget.isEnglish
            ? 'Use only Latin letters, numbers and _'
            : 'Используйте латинские буквы, цифры и _',
      );
      return false;
    }

    return true;
  }

  bool _validateContact() {
    final value = _contactController.text.trim();

    if (value.isEmpty) {
      _showMessage(
        widget.isEnglish
            ? 'Enter your email or phone number'
            : 'Введите почту или номер телефона',
      );
      return false;
    }

    if (_isEmail) {
      final emailPattern =
          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

      if (!emailPattern.hasMatch(value)) {
        _showMessage(
          widget.isEnglish
              ? 'Enter a valid email address'
              : 'Введите корректный адрес почты',
        );
        return false;
      }
    } else {
      final phonePattern = RegExp(r'^\+?[\d\s()-]{7,}$');

      if (!phonePattern.hasMatch(value)) {
        _showMessage(
          widget.isEnglish
              ? 'Enter a valid phone number'
              : 'Введите корректный номер телефона',
        );
        return false;
      }
    }

    return true;
  }

  bool _validateCode() {
    final code = _codeController.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      _showMessage(
        widget.isEnglish
            ? 'Enter the 6-digit confirmation code'
            : 'Введите корректный код из 6 цифр',
      );
      return false;
    }

    return true;
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();

    if (_currentStep == 0) {
      if (!_validateNickname()) return;

      setState(() {
        _currentStep = 1;
      });
      return;
    }

    if (_currentStep == 1) {
      if (!_validateContact()) return;

      setState(() {
        _currentStep = 2;
      });
      return;
    }

    if (_currentStep == 3) {
      if (!_validateCode()) return;

      setState(() {
        _currentStep = 4;
      });
      return;
    }

    if (_currentStep == 4) {
      _finishRegistration();
    }
  }

  void _continueAfterConfirmation() {
    FocusScope.of(context).unfocus();

    _codeController.clear();

    setState(() {
      _currentStep = 3;
    });
  }

  void _finishRegistration() {
    if (_passwordController.text.length < 8) {
      _showMessage(
        widget.isEnglish
            ? 'Password must contain at least 8 characters'
            : 'Пароль должен содержать минимум 8 символов',
      );
      return;
    }

    FocusScope.of(context).unfocus();

    _showMessage(
      widget.isEnglish
          ? 'Registration form completed. Server connection will be added later.'
          : 'Форма регистрации заполнена. Подключение сервера будет добавлено позже.',
    );
  }

  void _back() {
    FocusScope.of(context).unfocus();

    if (_currentStep > 0) {
      setState(() {
        if (_currentStep == 3) {
          _currentStep = 2;
        } else if (_currentStep == 2) {
          _currentStep = 1;
        } else {
          _currentStep--;
        }

        _passwordVisible = false;
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _editContact() {
    FocusScope.of(context).unfocus();

    setState(() {
      _currentStep = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isEnglish = widget.isEnglish;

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

            final bottomKeyboardSpace = keyboardOpen
                ? (keyboardHeight - media.viewPadding.bottom)
                    .clamp(
                      0.0,
                      constraints.maxHeight * 0.65,
                    )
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
                              isEnglish ? 'Back' : 'Назад',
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
                          errorBuilder: (context, error, stackTrace) {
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

                  Text(
                    isEnglish ? 'Registration' : 'Регистрация',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: titleSize,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),

                  SizedBox(height: titleGap),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      _currentStep == 2
                          ? (isEnglish
                              ? 'Confirm your contact details'
                              : 'Подтвердите контактные данные')
                          : _currentStep == 3
                              ? (isEnglish
                                  ? 'Enter the confirmation code'
                                  : 'Введите код подтверждения')
                              : (isEnglish
                                  ? 'Create your Bingo account'
                                  : 'Создайте аккаунт в Bingo'),
                      key: ValueKey(_currentStep),
                      textAlign: TextAlign.center,
                      maxLines: 2,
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
                    _RegistrationInputField(
                      key: ValueKey('field_$_currentStep'),
                      height: fieldHeight,
                      controller: _currentController,
                      focusNode: _currentFocus,
                      hint: _fieldHint,
                      icon: _fieldIcon,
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
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _nextStep(),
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

                  if (_currentStep != 2) ...[
                    SizedBox(height: compact ? 8 : 11),
                    Text(
                      _fieldHelper,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: compact ? 12 : 13,
                        height: 1.4,
                        color: secondaryText,
                      ),
                    ),
                  ],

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
                                : Icons.sms_outlined,
                            color: primaryText,
                            size: 32,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            isEnglish
                                ? 'Stop! First, confirm that you are the owner of ${_isEmail ? 'this email address' : 'this phone number'}.'
                                : 'Стоп! Сначала подтвердите, что вы и есть владелец ${_isEmail ? 'этой почты' : 'этого номера телефона'}.',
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
                            _contactController.text.trim(),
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
                            isEnglish
                                ? (_isEmail
                                    ? 'A 6-digit confirmation code will be sent to your email.'
                                    : 'An SMS with a 6-digit confirmation code will be sent to your phone.')
                                : (_isEmail
                                    ? 'На эту почту придёт письмо с кодом подтверждения из 6 цифр.'
                                    : 'На этот номер придёт SMS с кодом подтверждения из 6 цифр.'),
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
                          isEnglish
                              ? 'Change contact details'
                              : 'Изменить контактные данные',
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
                      isEnglish
                          ? 'The code is sent to:'
                          : 'Код будет отправлен на:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 13,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _contactController.text.trim(),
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
                    SizedBox(height: bottomKeyboardSpace),
                  ] else ...[
                    const Spacer(),

                    AnimatedTap(
                      borderRadius: BorderRadius.circular(50),
                      onTap: _currentStep == 2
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
                              color: buttonBackground.withOpacity(0.14),
                              blurRadius: 16,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Text(
                            _currentStep == 2
                                ? (isEnglish
                                    ? 'Enter confirmation code'
                                    : 'Перейти к вводу кода')
                                : _currentStep == 3
                                    ? (isEnglish
                                        ? 'Confirm code'
                                        : 'Подтвердить код')
                                    : _currentStep == 4
                                        ? (isEnglish
                                            ? 'Create account'
                                            : 'Создать аккаунт')
                                        : (isEnglish
                                            ? 'Continue'
                                            : 'Продолжить'),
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
                                text: isEnglish
                                    ? 'Already have an account? '
                                    : 'Уже есть аккаунт? ',
                              ),
                              TextSpan(
                                text: isEnglish ? 'Log in' : 'Войти',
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
  final TextInputAction textInputAction;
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
    required this.textInputAction,
    this.obscureText = false,
    this.suffix,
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
              textInputAction: textInputAction,
              inputFormatters: inputFormatters,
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

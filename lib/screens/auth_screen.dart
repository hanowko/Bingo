
import 'package:flutter/material.dart';

class AuthScreen extends StatefulWidget {
  final bool isDark;
  final bool isEnglish;

  const AuthScreen({
    super.key,
    required this.isDark,
    required this.isEnglish,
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

  String get _displayName {
    String login = _loginController.text.trim();

    if (login.contains('@')) {
      login = login.split('@').first;
    } else if (RegExp(r'^[+\d\s()-]+$').hasMatch(login)) {
      return widget.isEnglish ? 'friend' : 'друг';
    }

    if (login.isEmpty) {
      return widget.isEnglish ? 'friend' : 'друг';
    }

    return login[0].toUpperCase() + login.substring(1);
  }

  String get _welcomeMessage {
    if (widget.isEnglish) {
      return 'Welcome, $_displayName!\nYou\'re almost signed in';
    }

    return 'Добро пожаловать, $_displayName!\nВы почти вошли в аккаунт';
  }

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();

    _loginFocusNode.dispose();
    _passwordFocusNode.dispose();

    super.dispose();
  }

  void _continueToPassword() {
    if (_loginController.text.trim().isEmpty) {
      _showMessage(
        widget.isEnglish
            ? 'Enter your username, phone or email'
            : 'Введите никнейм, телефон или почту',
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _passwordStep = true;
    });
  }

  void _back() {
    FocusScope.of(context).unfocus();

    if (_passwordStep) {
      setState(() {
        _passwordStep = false;
        _passwordController.clear();
        _passwordVisible = false;
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _finishLogin() {
    if (_passwordController.text.isEmpty) {
      _showMessage(
        widget.isEnglish
            ? 'Enter your password'
            : 'Введите пароль',
      );
      return;
    }

    FocusScope.of(context).unfocus();

    _showMessage(
      widget.isEnglish
          ? 'Test login completed!'
          : 'Тестовый вход выполнен!',
    );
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

    final borderColor = isDark
        ? const Color(0xFF55555A)
        : const Color(0xFF777780);

    return Scaffold(
      backgroundColor: background,
      resizeToAvoidBottomInset: false,

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final keyboardHeight =
                MediaQuery.of(context).viewInsets.bottom;

            final keyboardOpen = keyboardHeight > 0;

            final compact = constraints.maxHeight < 650;

            final buttonHeight = compact ? 54.0 : 56.0;
            final fieldHeight = compact ? 58.0 : 62.0;
            final titleSize = compact ? 27.0 : 30.0;
            final gap = compact ? 9.0 : 15.0;

            // Учитываем область клавиатуры.
            final bottomKeyboardSpace = keyboardOpen
                ? (keyboardHeight -
                        MediaQuery.of(context).viewPadding.bottom)
                    .clamp(0.0, constraints.maxHeight * 0.65)
                : 0.0;

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 24,
                vertical: compact ? 6 : 10,
              ),

              child: Column(
                children: [
                  // Кнопка назад
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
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

                  // Маскот
                  Expanded(
                    flex: keyboardOpen ? 2 : 5,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: keyboardOpen ? 0 : 5,
                        bottom: keyboardOpen ? 0 : 0,
                      ),
                      child: Image.asset(
                        _passwordStep
                            ? 'assets/images/maskots/maskot_login1.png'
                            : 'assets/images/maskots/mascot_login.png',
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

                  // Заголовок
                  Text(
                    isEnglish ? 'Login to Bingo' : 'Вход в Bingo',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: titleSize,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),

                  SizedBox(height: gap),

                  // Приветствие
                  Text(
                    _passwordStep
                        ? _welcomeMessage
                        : (isEnglish
                            ? 'Welcome back!'
                            : 'С возвращением!'),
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

                  if (_passwordStep) ...[
                    const SizedBox(height: 7),
                    Text(
                      isEnglish
                          ? 'Enter your account password'
                          : 'Введите пароль от аккаунта',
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

                  // =====================================
                  // ЕДИНСТВЕННОЕ ПОЛЕ ВВОДА
                  // Не переносим его в Stack при открытии
                  // клавиатуры — сохраняем FocusNode.
                  // =====================================

                  if (!_passwordStep)
                    _InputField(
                      key: const ValueKey('login_field'),
                      height: fieldHeight,
                      controller: _loginController,
                      focusNode: _loginFocusNode,
                      hint: isEnglish
                          ? 'Username, phone or email'
                          : 'Никнейм, телефон или почта',
                      icon: Icons.person_outline_rounded,
                      background: fieldBackground,
                      textColor: primaryText,
                      hintColor: secondaryText,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _continueToPassword(),
                    )
                  else
                    _InputField(
                      key: const ValueKey('password_field'),
                      height: fieldHeight,
                      controller: _passwordController,
                      focusNode: _passwordFocusNode,
                      hint: isEnglish ? 'Password' : 'Пароль',
                      icon: Icons.lock_outline_rounded,
                      background: fieldBackground,
                      textColor: primaryText,
                      hintColor: secondaryText,
                      obscureText: !_passwordVisible,
                      keyboardType: TextInputType.visiblePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _finishLogin(),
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
                          size: 21,
                        ),
                      ),
                    ),

                  // =====================================
                  // КЛАВИАТУРА
                  // Поле остаётся над ней.
                  // =====================================

                  if (keyboardOpen) ...[
                    SizedBox(height: bottomKeyboardSpace),
                  ] else ...[
                    const Spacer(),

                    // Основная кнопка
                    GestureDetector(
                      onTap: _passwordStep
                          ? _finishLogin
                          : _continueToPassword,
                      child: Container(
                        width: double.infinity,
                        height: buttonHeight,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: buttonBackground,
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Text(
                          _passwordStep
                              ? (isEnglish ? 'Finish' : 'Завершить')
                              : (isEnglish
                                  ? 'Continue'
                                  : 'Продолжить'),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: compact ? 17 : 18,
                            fontWeight: FontWeight.w700,
                            color: buttonText,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: compact ? 12 : 17),

                    // Разделитель
                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: borderColor.withOpacity(0.55),
                            thickness: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          child: Text(
                            isEnglish ? 'OR' : 'ИЛИ',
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

                    // Регистрация
                    GestureDetector(
                      onTap: () {
                        _showMessage(
                          isEnglish
                              ? 'Registration will be added soon'
                              : 'Регистрация будет добавлена позже',
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        height: buttonHeight,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: background,
                          borderRadius: BorderRadius.circular(50),
                          border: Border.all(
                            color: borderColor,
                            width: 1.3,
                          ),
                        ),
                        child: Text(
                          isEnglish ? 'Sign up' : 'Регистрация',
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

class _InputField extends StatelessWidget {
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

  const _InputField({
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

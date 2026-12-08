
import 'package:flutter/material.dart';

import 'auth_screen.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/responsive.dart';

class WelcomeScreen extends StatelessWidget {
  final bool isDark;
  final bool isEnglish;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<bool> onLanguageChanged;

  const WelcomeScreen({
    super.key,
    required this.isDark,
    required this.isEnglish,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);

    final background = isDark
        ? const Color(0xFF050505)
        : Colors.white;

    final primaryText = isDark
        ? const Color(0xFFF5F5F5)
        : const Color(0xFF303238);

    final secondaryText = isDark
        ? const Color(0xFFAAAAAF)
        : const Color(0xFF686970);

    final controlBackground = isDark
        ? const Color(0xFF202023)
        : const Color(0xFFF0F0F3);

    final buttonBackground = isDark
        ? const Color(0xFF29292D)
        : const Color(0xFF30343B);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.s(22),
          ),
          child: Column(
            children: [
              SizedBox(height: r.s(22)),

              // Верхняя панель
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Переключение темы
                  AnimatedTap(
                    borderRadius: BorderRadius.circular(50),
                    onTap: () {
                      onThemeChanged(!isDark);
                    },
                    child: Container(
                      width: r.s(48),
                      height: r.s(48),
                      decoration: BoxDecoration(
                        color: controlBackground,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isDark
                            ? Icons.wb_sunny_rounded
                            : Icons.nightlight_round,
                        color: primaryText,
                        size: r.s(23),
                      ),
                    ),
                  ),

                  // Переключение языка
                  AnimatedTap(
                    borderRadius: BorderRadius.circular(35),
                    onTap: () {
                      onLanguageChanged(!isEnglish);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.s(14),
                        vertical: r.s(11),
                      ),
                      decoration: BoxDecoration(
                        color: controlBackground,
                        borderRadius: BorderRadius.circular(35),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.language_rounded,
                            color: primaryText,
                            size: r.s(21),
                          ),

                          SizedBox(width: r.s(9)),

                          Text(
                            isEnglish
                                ? 'Продолжить на русском'
                                : 'Continue in English',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: r.s(12.5),
                              fontWeight: FontWeight.w500,
                              color: primaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: r.v(0.035)),

              // Статичный маскот
              Expanded(
                flex: 6,
                child: Center(
                  child: Image.asset(
                    'assets/images/maskots/maskot_1.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.chat_bubble_rounded,
                        size: r.s(110),
                        color: primaryText,
                      );
                    },
                  ),
                ),
              ),

              SizedBox(height: r.s(4)),

              // Заголовок
              Text(
                isEnglish ? 'Hello!' : 'Привет!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: r.s(32),
                  fontWeight: FontWeight.w800,
                  color: primaryText,
                ),
              ),

              SizedBox(height: r.s(4)),

              // Подзаголовок
              Text(
                isEnglish
                    ? 'We are happy to see you in Bingo'
                    : 'Рады тебя видеть в Bingo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: r.s(16),
                  fontWeight: FontWeight.w500,
                  color: secondaryText,
                ),
              ),

              SizedBox(height: r.v(0.027)),

              // Описание
              Text(
                isEnglish
                    ? 'Communicate, share moments\nand stay connected'
                    : 'Общайся, делись моментами\nи оставайся на связи',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: r.s(14),
                  height: 1.5,
                  fontWeight: FontWeight.w400,
                  color: secondaryText,
                ),
              ),

              const Spacer(),

              // Основная кнопка
              AnimatedTap(
                borderRadius: BorderRadius.circular(50),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => AuthScreen(
                        isDark: isDark,
                        isEnglish: isEnglish,
                      ),
                    ),
                  );
                },
                child: Container(
                  width: double.infinity,
                  height: r.s(58),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: buttonBackground,
                    borderRadius: BorderRadius.circular(50),
                    boxShadow: [
                      BoxShadow(
                        color: buttonBackground.withValues(
                          alpha: 0.16,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Text(
                    isEnglish ? 'Get started' : 'Начать',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: r.s(19),
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              SizedBox(height: r.s(20)),
            ],
          ),
        ),
      ),
    );
  }
}

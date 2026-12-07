
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_screen.dart';

import '../core/utils/responsive.dart';

class WelcomeScreen extends StatefulWidget {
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
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _introController;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _introController.forward();
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  Widget _reveal(
    Widget child, {
    required double start,
    required double end,
  }) {
    final animation = CurvedAnimation(
      parent: _introController,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.045),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);

    final isDark = widget.isDark;
    final isEnglish = widget.isEnglish;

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
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        color: background,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: r.s(22),
            ),
            child: Column(
              children: [
                SizedBox(height: r.s(22)),

                // Верхняя панель
                _reveal(
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      _AnimatedTap(
                        onTap: () {
                          widget.onThemeChanged(!isDark);
                        },
                        child: AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 350),
                          width: r.s(48),
                          height: r.s(48),
                          decoration: BoxDecoration(
                            color: controlBackground,
                            shape: BoxShape.circle,
                          ),
                          child: AnimatedSwitcher(
                            duration:
                                const Duration(milliseconds: 400),
                            switchInCurve: Curves.easeOutCubic,
                            transitionBuilder: (child, animation) {
                              return RotationTransition(
                                turns: Tween<double>(
                                  begin: 0.85,
                                  end: 1,
                                ).animate(animation),
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              );
                            },
                            child: Icon(
                              isDark
                                  ? Icons.wb_sunny_rounded
                                  : Icons.nightlight_round,
                              key: ValueKey(isDark),
                              color: primaryText,
                              size: r.s(23),
                            ),
                          ),
                        ),
                      ),

                      _AnimatedTap(
                        onTap: () {
                          widget.onLanguageChanged(!isEnglish);
                        },
                        child: AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 350),
                          padding: EdgeInsets.symmetric(
                            horizontal: r.s(14),
                            vertical: r.s(11),
                          ),
                          decoration: BoxDecoration(
                            color: controlBackground,
                            borderRadius:
                                BorderRadius.circular(35),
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
                              AnimatedSwitcher(
                                duration:
                                    const Duration(milliseconds: 300),
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.15),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Text(
                                  isEnglish
                                      ? 'Продолжить на русском'
                                      : 'Continue in English',
                                  key: ValueKey(isEnglish),
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: r.s(12.5),
                                    fontWeight: FontWeight.w500,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  start: 0,
                  end: 0.5,
                ),

                SizedBox(height: r.v(0.035)),

                // Статичный маскот
                Expanded(
                  flex: 6,
                  child: _reveal(
                    Center(
                      child: Image.asset(
                        'assets/images/maskots/mascot_welcome.png',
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
                    start: 0.05,
                    end: 0.65,
                  ),
                ),

                SizedBox(height: r.s(4)),

                // Заголовок
                _reveal(
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.12),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      isEnglish ? 'Hello!' : 'Привет!',
                      key: ValueKey('title_$isEnglish'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: r.s(32),
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                    ),
                  ),
                  start: 0.25,
                  end: 0.75,
                ),

                SizedBox(height: r.s(4)),

                // Подзаголовок
                _reveal(
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Text(
                      isEnglish
                          ? 'We are happy to see you in Bingo'
                          : 'Рады тебя видеть в Bingo',
                      key: ValueKey('subtitle_$isEnglish'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: r.s(16),
                        fontWeight: FontWeight.w500,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  start: 0.35,
                  end: 0.8,
                ),

                SizedBox(height: r.v(0.027)),

                // Описание
                _reveal(
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Text(
                      isEnglish
                          ? 'Communicate, share moments\nand stay connected'
                          : 'Общайся, делись моментами\nи оставайся на связи',
                      key: ValueKey('description_$isEnglish'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: r.s(14),
                        height: 1.5,
                        fontWeight: FontWeight.w400,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  start: 0.4,
                  end: 0.85,
                ),

                const Spacer(),

                // Основная кнопка
                _reveal(
                  _AnimatedTap(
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
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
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
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(
                          isEnglish ? 'Get started' : 'Начать',
                          key: ValueKey('button_$isEnglish'),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: r.s(19),
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  start: 0.5,
                  end: 1,
                ),

                SizedBox(height: r.s(20)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Плавная анимация нажатия без изменения размера
class _AnimatedTap extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _AnimatedTap({
    required this.child,
    required this.onTap,
  });

  @override
  State<_AnimatedTap> createState() => _AnimatedTapState();
}

class _AnimatedTapState extends State<_AnimatedTap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) {
      setState(() {
        _pressed = value;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTap: () {
        _setPressed(false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        foregroundDecoration: BoxDecoration(
          color: Colors.white.withValues(
            alpha: _pressed ? 0.10 : 0,
          ),
          borderRadius: BorderRadius.circular(50),
        ),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: _pressed ? 0.82 : 1,
          child: widget.child,
        ),
      ),
    );
  }
}

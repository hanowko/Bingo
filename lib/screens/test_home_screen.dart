
import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';

class TestHomeScreen extends StatefulWidget {
  final String nickname;
  final Future<void> Function() onLogout;
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<bool> onLanguageChanged;

  const TestHomeScreen({
    super.key,
    required this.nickname,
    required this.onLogout,
    required this.isDark,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  @override
  State<TestHomeScreen> createState() => _TestHomeScreenState();
}

class _TestHomeScreenState extends State<TestHomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _photoController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _photoScale;
  late final Animation<double> _photoRotation;

  bool _isLoggingOut = false;

  bool get _isEnglish =>
      Localizations.localeOf(context).languageCode == 'en';

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Curves.easeOutCubic,
      ),
    );

    _photoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );

    final photoAnimation = CurvedAnimation(
      parent: _photoController,
      curve: Curves.elasticOut,
    );

    _photoScale = Tween<double>(
      begin: 0.80,
      end: 1.0,
    ).animate(photoAnimation);

    _photoRotation = Tween<double>(
      begin: -0.07,
      end: 0.0,
    ).animate(photoAnimation);

    _entryController.forward();
    _photoController.value = 1;
  }

  @override
  void dispose() {
    _entryController.dispose();
    _photoController.dispose();
    super.dispose();
  }

  void _animatePhoto() {
    _photoController.forward(from: 0);
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await widget.onLogout();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEnglish
                ? 'Could not log out. Try again.'
                : 'Не удалось выйти из аккаунта. Попробуйте ещё раз.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);
    final l10n = AppLocalizations.of(context);

    final isDark = widget.isDark;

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

    final nickname = widget.nickname.trim().isEmpty
        ? 'Пользователь'
        : widget.nickname.trim();

    final photoWidth = (r.width * 0.70)
        .clamp(220.0, 285.0)
        .toDouble();

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.s(22),
                        vertical: r.s(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Верхняя панель.
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              AnimatedTap(
                                borderRadius:
                                    BorderRadius.circular(50),
                                onTap: () {
                                  widget.onThemeChanged(!isDark);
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

                              AnimatedTap(
                                borderRadius:
                                    BorderRadius.circular(35),
                                onTap: () {
                                  widget.onLanguageChanged(
                                    !_isEnglish,
                                  );
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: r.s(15),
                                    vertical: r.s(12),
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
                                        size: r.s(20),
                                      ),
                                      SizedBox(width: r.s(9)),
                                      Text(
                                        l10n.text(
                                          'welcomeSwitchLanguage',
                                        ),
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

                          SizedBox(height: r.s(22)),

                          // Фотография с анимацией.
                          GestureDetector(
                            onTap: _animatePhoto,
                            child: AnimatedBuilder(
                              animation: _photoController,
                              builder: (context, child) {
                                return Transform.rotate(
                                  angle: _photoRotation.value,
                                  child: Transform.scale(
                                    scale: _photoScale.value,
                                    child: child,
                                  ),
                                );
                              },
                              child: Container(
                                width: photoWidth,
                                height: photoWidth * 1.39,
                                decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(25),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: isDark ? 0.30 : 0.12,
                                      ),
                                      blurRadius: 28,
                                      offset: const Offset(0, 13),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(25),
                                  child: Image.asset(
                                    'assets/images/profile_test.webp',
                                    fit: BoxFit.cover,
                                    errorBuilder: (
                                      context,
                                      error,
                                      stackTrace,
                                    ) {
                                      return Container(
                                        color: controlBackground,
                                        alignment: Alignment.center,
                                        child: Icon(
                                          Icons.person_rounded,
                                          size: 100,
                                          color: secondaryText,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: r.s(30)),

                          // Приветствие.
                          Text(
                            _isEnglish ? 'Hello!' : 'Привет!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: r.s(34),
                              fontWeight: FontWeight.w800,
                              color: primaryText,
                            ),
                          ),

                          SizedBox(height: r.s(5)),

                          Text(
                            _isEnglish
                                ? 'Glad to see you in Bingo'
                                : 'Рады тебя видеть в Bingo',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: r.s(17),
                              fontWeight: FontWeight.w500,
                              color: secondaryText,
                            ),
                          ),

                          SizedBox(height: r.s(20)),

                          // Никнейм пользователя.
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: r.s(22),
                              vertical: r.s(12),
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
                                  Icons.person_rounded,
                                  size: r.s(19),
                                  color: secondaryText,
                                ),
                                SizedBox(width: r.s(9)),
                                Text(
                                  '@$nickname',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: r.s(16),
                                    fontWeight: FontWeight.w700,
                                    color: primaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: r.s(19)),

                          Text(
                            _isEnglish
                                ? 'Chat, share moments\\nand stay connected'
                                : 'Общайся, делись моментами\\nи оставайся на связи',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: r.s(15),
                              height: 1.55,
                              fontWeight: FontWeight.w400,
                              color: secondaryText,
                            ),
                          ),

                          SizedBox(height: r.s(35)),

                          // Кнопка выхода.
                          AnimatedTap(
                            borderRadius: BorderRadius.circular(50),
                            onTap: _isLoggingOut ? null : _logout,
                            child: Container(
                              width: double.infinity,
                              height: r.s(60),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: buttonBackground,
                                borderRadius:
                                    BorderRadius.circular(50),
                              ),
                              child: _isLoggingOut
                                  ? SizedBox(
                                      width: r.s(23),
                                      height: r.s(23),
                                      child:
                                          const CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _isEnglish
                                          ? 'Log out'
                                          : 'Выйти из аккаунта',
                                      style: TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontSize: r.s(18),
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),

                          SizedBox(height: r.s(12)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

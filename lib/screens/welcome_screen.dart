
import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import 'auth_screen.dart';

class WelcomeScreen extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<bool> onLanguageChanged;

  const WelcomeScreen({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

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

    _slideAnimation =
        Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _entryController,
            curve: Curves.easeOutCubic,
          ),
        );

    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);
    final l10n = AppLocalizations.of(context);

    final isEnglish =
        Localizations.localeOf(context).languageCode == 'en';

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
        ? Colors.white
        : const Color(0xFF202023);

    final buttonText = isDark
        ? const Color(0xFF111111)
        : Colors.white;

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
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.s(22),
                        ),
                        child: Column(
                          children: [
                            SizedBox(height: r.s(22)),

                            // Верхняя панель.
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                // Переключение темы.
                                AnimatedTap(
                                  borderRadius:
                                      BorderRadius.circular(50),
                                  onTap: () {
                                    widget.onThemeChanged(!isDark);
                                  },
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 300),
                                    width: r.s(48),
                                    height: r.s(48),
                                    decoration: BoxDecoration(
                                      color: controlBackground,
                                      shape: BoxShape.circle,
                                    ),
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      transitionBuilder:
                                          (child, animation) {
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

                                // Переключение языка.
                                AnimatedTap(
                                  borderRadius:
                                      BorderRadius.circular(35),
                                  onTap: () {
                                    widget.onLanguageChanged(!isEnglish);
                                  },
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 250),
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
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          child: Text(
                                            l10n.text(
                                              'welcomeSwitchLanguage',
                                            ),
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

                            SizedBox(height: r.v(0.035)),

                            // Маскот.
                            Expanded(
                              flex: 6,
                              child: Center(
                                child: Image.asset(
                                  'assets/images/maskots/maskot_1.png',
                                  fit: BoxFit.contain,
                                  errorBuilder:
                                      (context, error, stackTrace) {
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

                            AnimatedSwitcher(
                              duration:
                                  const Duration(milliseconds: 220),
                              child: Text(
                                l10n.text('welcomeHello'),
                                key: ValueKey(
                                  l10n.text('welcomeHello'),
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: r.s(32),
                                  fontWeight: FontWeight.w800,
                                  color: primaryText,
                                ),
                              ),
                            ),

                            SizedBox(height: r.s(4)),

                            AnimatedSwitcher(
                              duration:
                                  const Duration(milliseconds: 220),
                              child: Text(
                                l10n.text('welcomeSubtitle'),
                                key: ValueKey(
                                  l10n.text('welcomeSubtitle'),
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: r.s(16),
                                  fontWeight: FontWeight.w500,
                                  color: secondaryText,
                                ),
                              ),
                            ),

                            SizedBox(height: r.v(0.027)),

                            AnimatedSwitcher(
                              duration:
                                  const Duration(milliseconds: 220),
                              child: Text(
                                l10n.text('welcomeDescription'),
                                key: ValueKey(
                                  l10n.text('welcomeDescription'),
                                ),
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

                            const Spacer(),

                            // Основная кнопка.
                            AnimatedTap(
                              borderRadius:
                                  BorderRadius.circular(50),
                              onTap: () {
                                Navigator.of(context).push(
                                  PageRouteBuilder<void>(
                                    transitionDuration:
                                        const Duration(milliseconds: 320),
                                    pageBuilder: (
                                      context,
                                      animation,
                                      secondaryAnimation,
                                    ) {
                                      return AuthScreen(isDark: isDark);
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
                              },
                              child: Container(
                                width: double.infinity,
                                height: r.s(58),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: buttonBackground,
                                  borderRadius:
                                      BorderRadius.circular(50),
                                  boxShadow: [
                                    BoxShadow(
                                      color: buttonBackground.withValues(
                                        alpha: 0.12,
                                      ),
                                      blurRadius: 16,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  l10n.text('welcomeGetStarted'),
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: r.s(19),
                                    fontWeight: FontWeight.w600,
                                    color: buttonText,
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: r.s(20)),
                          ],
                        ),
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

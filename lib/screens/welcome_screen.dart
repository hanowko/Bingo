import 'chat_style_screen.dart';
import '../core/theme/app_colors.dart';
import '../widgets/language_switcher.dart';
import '../widgets/theme_switcher.dart';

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
        Tween<Offset>(begin: const Offset(0, 0.035), end: Offset.zero).animate(
          CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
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

    final isEnglish = Localizations.localeOf(context).languageCode == 'en';

    final isDark = widget.isDark;

    final background = isDark
        ? AppColors.darkBackground
        : AppColors.lightSurface;

    final primaryText = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    final secondaryText = isDark
        ? AppColors.darkSecondaryText
        : AppColors.muted;

    final buttonBackground = isDark
        ? AppColors.lightSurface
        : AppColors.darkField;

    final buttonText = isDark ? AppColors.darkBar : AppColors.lightSurface;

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
                        padding: EdgeInsets.symmetric(horizontal: r.s(22)),
                        child: Column(
                          children: [
                            SizedBox(height: r.s(22)),

                            // Верхняя панель.
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                ThemeSwitcher(
                                  isDark: isDark,
                                  onChanged: widget.onThemeChanged,
                                ),
                                IconButton.filledTonal(
                                  tooltip: isEnglish
                                      ? 'Chat appearance'
                                      : 'Оформление чатов',
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => const ChatStyleScreen(
                                        allowPhoto: false,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.palette_outlined,
                                    size: 21,
                                  ),
                                ),
                                LanguageSwitcher(
                                  isEnglish: isEnglish,
                                  onChanged: widget.onLanguageChanged,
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

                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                l10n.text('welcomeHello'),
                                key: ValueKey(l10n.text('welcomeHello')),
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
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                l10n.text('welcomeSubtitle'),
                                key: ValueKey(l10n.text('welcomeSubtitle')),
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
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                l10n.text('welcomeDescription'),
                                key: ValueKey(l10n.text('welcomeDescription')),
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
                              borderRadius: BorderRadius.circular(50),
                              onTap: () {
                                Navigator.of(context).push(
                                  PageRouteBuilder<void>(
                                    transitionDuration: const Duration(
                                      milliseconds: 320,
                                    ),
                                    pageBuilder:
                                        (
                                          context,
                                          animation,
                                          secondaryAnimation,
                                        ) {
                                          return AuthScreen(isDark: isDark);
                                        },
                                    transitionsBuilder:
                                        (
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
                                  borderRadius: BorderRadius.circular(50),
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

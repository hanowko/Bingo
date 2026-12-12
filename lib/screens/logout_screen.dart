import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';
import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';
import '../widgets/inline_field_message.dart';

class LogoutScreen extends StatefulWidget {
  final Future<void> Function() onLogout;

  const LogoutScreen({
    super.key,
    required this.onLogout,
  });

  @override
  State<LogoutScreen> createState() => _LogoutScreenState();
}

class _LogoutScreenState extends State<LogoutScreen> {
  bool _isLoading = false;
  String? _error;

  AppLocalizations get _l10n =>
      AppLocalizations.of(context);

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background => _isDark
      ? const Color(0xFF050505)
      : Colors.white;

  Color get _primaryText => _isDark
      ? const Color(0xFFF5F5F7)
      : const Color(0xFF29292E);

  Color get _secondaryText => _isDark
      ? const Color(0xFFAAAAAF)
      : const Color(0xFF777780);

  Color get _fieldBackground => _isDark
      ? const Color(0xFF202023)
      : const Color(0xFFF0EFF4);

  Color get _buttonBackground => _isDark
      ? const Color(0xFFF3F3F5)
      : const Color(0xFF303036);

  Color get _buttonText => _isDark
      ? const Color(0xFF252529)
      : Colors.white;

  void _back() {
    if (_isLoading) return;

    Navigator.of(context).maybePop();
  }

  Future<void> _logout() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await widget.onLogout();

      // ApiService.clearToken() очищает локальную сессию.
      // BingoApp реагирует на изменение SessionStore
      // и самостоятельно возвращает пользователя на WelcomeScreen.
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = _l10n.text('logoutScreenError');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final responsive = Responsive(context);

    return Scaffold(
      backgroundColor: _background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 650;

            final imageHeight = (constraints.maxHeight * 0.35)
                .clamp(160.0, 300.0)
                .toDouble();

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: responsive.s(24),
                vertical: responsive.s(compact ? 6 : 10),
              ),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedTap(
                      onTap: _back,
                      borderRadius: BorderRadius.circular(40),
                      child: Container(
                        height: responsive.s(40),
                        padding: EdgeInsets.symmetric(
                          horizontal: responsive.s(13),
                        ),
                        decoration: BoxDecoration(
                          color: _fieldBackground,
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: responsive.s(16),
                              color: _primaryText,
                            ),
                            SizedBox(width: responsive.s(5)),
                            Text(
                              _l10n.text('back'),
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: responsive.s(14),
                                fontWeight: FontWeight.w500,
                                color: _primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: imageHeight,
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              -responsive.s(45),
                            ),
                            child: Image.asset(
                              'assets/images/maskots/maskot_7.png',
                              fit: BoxFit.contain,
                              errorBuilder: (
                                context,
                                error,
                                stackTrace,
                              ) {
                                return Icon(
                                  Icons.sentiment_dissatisfied_rounded,
                                  size: responsive.s(85),
                                  color: _secondaryText,
                                );
                              },
                            ),
                          ),
                        ),

                        SizedBox(
                          height: responsive.s(12),
                        ),

                        Text(
                          _l10n.text('logoutScreenTitle'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: responsive.s(compact ? 27 : 30),
                            fontWeight: FontWeight.w800,
                            color: _primaryText,
                          ),
                        ),

                        SizedBox(
                          height: responsive.s(12),
                        ),

                        Text(
                          _l10n.text('logoutScreenSubtitle'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: responsive.s(15),
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                            color: _secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_error != null)
                    InlineFieldMessage(
                      helper: '',
                      error: _error,
                      textAlign: TextAlign.center,
                    ),

                  SizedBox(
                    width: double.infinity,
                    height: responsive.s(56),
                    child: AnimatedTap(
                      onTap: _isLoading ? null : _logout,
                      borderRadius: BorderRadius.circular(40),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _buttonBackground,
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: _isLoading
                            ? SizedBox(
                                width: responsive.s(22),
                                height: responsive.s(22),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _buttonText,
                                ),
                              )
                            : Text(
                                _l10n.text('logoutScreenButton'),
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: responsive.s(15),
                                  fontWeight: FontWeight.w700,
                                  color: _buttonText,
                                ),
                              ),
                      ),
                    ),
                  ),

                  SizedBox(height: responsive.s(12)),

                  AnimatedTap(
                    onTap: _back,
                    borderRadius: BorderRadius.circular(30),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: responsive.s(18),
                        vertical: responsive.s(11),
                      ),
                      child: Text(
                        _l10n.text('logoutScreenStay'),
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: responsive.s(13),
                          fontWeight: FontWeight.w600,
                          color: _secondaryText,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: responsive.s(8)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
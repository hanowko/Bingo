import 'package:flutter/material.dart';

import '../services/chat_api_service.dart';
import '../services/profile_api_service.dart';
import '../widgets/bingo_background_pattern.dart';
import '../widgets/user_avatar.dart';

class PublicProfileScreen extends StatefulWidget {
  final int userId;
  final String? fallbackName;
  final String? fallbackUsername;

  const PublicProfileScreen({
    super.key,
    required this.userId,
    this.fallbackName,
    this.fallbackUsername,
  });

  @override
  State<PublicProfileScreen> createState() =>
      _PublicProfileScreenState();
}

class _PublicProfileScreenState
    extends State<PublicProfileScreen> {
  Map<String, dynamic>? _profile;

  bool _loading = true;
  String? _error;

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _background =>
      _isDark
          ? const Color(0xFF050505)
          : const Color(0xFFF8F8FC);

  Color get _surface =>
      _isDark
          ? const Color(0xFF19191D)
          : Colors.white;

  Color get _primaryText =>
      _isDark
          ? const Color(0xFFF5F5F7)
          : const Color(0xFF202027);

  Color get _secondaryText =>
      _isDark
          ? const Color(0xFF96969E)
          : const Color(0xFF777780);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final profile =
          await ChatApiService.getUserProfile(
        widget.userId,
      );

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error =
            'Не удалось загрузить профиль. Проверьте соединение.';
      });
    }
  }

  Widget _buildCover() {
    final coverUrl =
        ProfileApiService.resolveMediaUrl(
      _profile?['coverUrl'] ??
          _profile?['cover_url'],
    );

    if (coverUrl == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF9656E8),
              Color(0xFF6540B8),
              Color(0xFF211B2C),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      );
    }

    return Image.network(
      coverUrl,
      fit: BoxFit.cover,
      errorBuilder: (
        context,
        error,
        stackTrace,
      ) {
        return const ColoredBox(
          color: Color(0xFF29202F),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = (
      _profile?['displayName'] ??
      widget.fallbackName ??
      'Пользователь'
    ).toString();

    final username = (
      _profile?['username'] ??
      widget.fallbackUsername ??
      ''
    ).toString();

    final avatarUrl =
        ProfileApiService.resolveMediaUrl(
      _profile?['avatarUrl'] ??
          _profile?['avatar_url'],
    );

    final bio =
        (_profile?['bio'] ?? '').toString().trim();

    return Scaffold(
      backgroundColor: _background,

      appBar: AppBar(
        backgroundColor: _isDark
            ? const Color(0xFF0D0D10)
            : Colors.white,
        foregroundColor: _primaryText,
        elevation: 0,
        title: const Text(
          'Профиль',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      body: Stack(
        children: [
          Positioned.fill(
            child: BingoBackgroundPattern(
              isDark: _isDark,
            ),
          ),

          if (_loading)
            const Center(
              child: CircularProgressIndicator(),
            )
          else if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _secondaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadProfile,
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            )
          else
            RefreshIndicator(
              onRefresh: _loadProfile,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.only(
                  bottom: 28,
                ),
                children: [
                  const SizedBox(height: 12),

                  // Обложка
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                    ),
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(18),
                      child: SizedBox(
                        height: 165,
                        width: double.infinity,
                        child: _buildCover(),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Аватар
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                    ),
                    child: Row(
                      children: [
                        UserAvatar(
                          imageUrl: avatarUrl,
                          name: name,
                          size: 100,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),

                  // Имя
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                    ),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: TextStyle(
                              color: _primaryText,
                              fontFamily: 'Montserrat',
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),

                        if (_profile?['isVerified'] == true) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.verified_rounded,
                            color: _secondaryText,
                            size: 19,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Никнейм
                  if (username.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        5,
                        20,
                        0,
                      ),
                      child: Text(
                        '@${username.replaceFirst('@', '')}',
                        style: TextStyle(
                          color: _secondaryText,
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // О себе
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius:
                            BorderRadius.circular(17),
                        border: Border.all(
                          color: _isDark
                              ? const Color(0xFF29292E)
                              : const Color(0xFFE5E5EA),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'О себе',
                            style: TextStyle(
                              color: _primaryText,
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            bio.isEmpty
                                ? 'Пользователь пока ничего не рассказал о себе.'
                                : bio,
                            style: TextStyle(
                              color: _secondaryText,
                              fontFamily: 'Montserrat',
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_profile?['createdAt'] != null) ...[
                    const SizedBox(height: 12),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      child: Text(
                        'В Bingo с ${_formatDate(_profile!['createdAt'])}',
                        style: TextStyle(
                          color: _secondaryText,
                          fontSize: 11,
                          fontFamily: 'Montserrat',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(
      value.toString(),
    );

    if (date == null) return '';

    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');

    return '$day.$month.${local.year}';
  }
}
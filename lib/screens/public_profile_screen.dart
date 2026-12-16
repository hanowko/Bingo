import 'package:flutter/material.dart';

import 'profile_screen.dart';

class PublicProfileScreen extends StatelessWidget {
  final int userId;
  final bool fromChat;
  final String? fallbackName;
  final String? fallbackUsername;

  const PublicProfileScreen({
    super.key,
    this.fromChat = false,
    required this.userId,
    this.fallbackName,
    this.fallbackUsername,
  });

  @override
  Widget build(BuildContext context) => ProfileScreen(
    userId: userId,
    fromChat: fromChat,
    profile: ProfileData(
      nickname: fallbackName ?? fallbackUsername ?? '',
      username: fallbackUsername,
    ),
  );
}

import '../core/theme/app_colors.dart';

import 'package:flutter/material.dart';

import '../services/profile_api_service.dart';

class UserAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double size;

  const UserAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 50,
  });

  String get _initial {
    final value = name.trim();

    if (value.isEmpty) return '?';

    return String.fromCharCode(value.runes.first).toUpperCase();
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.lavender, AppColors.violet],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initial,
        style: TextStyle(
          color: AppColors.lightSurface,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          fontFamily: 'Montserrat',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = ProfileApiService.resolveMediaUrl(imageUrl);

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: url == null
            ? _fallback()
            : Image.network(
                url,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
                width: size,
                height: size,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  return progress == null ? child : _fallback();
                },
                errorBuilder: (context, error, stackTrace) {
                  return _fallback();
                },
              ),
      ),
    );
  }
}

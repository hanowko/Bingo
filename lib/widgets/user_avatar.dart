import 'package:cached_network_image/cached_network_image.dart';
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

    return value.characters.first.toUpperCase();
  }

  Widget _fallback(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).colorScheme.primaryContainer,
      ),
      alignment: Alignment.center,
      child: Text(
        _initial,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onPrimaryContainer,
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
            ? _fallback(context)
            : CachedNetworkImage(
                imageUrl: ProfileApiService.preview(
                  url,
                  size <= 64 ? 128 : 512,
                ),
                memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
                width: size,
                height: size,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 120),
                placeholder: (context, _) => _fallback(context),
                errorWidget: (context, _, _) => _fallback(context),
              ),
      ),
    );
  }
}

import '../services/profile_api_service.dart';
import 'bingo_actions.dart';
import '../widgets/bingo_ui.dart';
import '../core/theme/app_colors.dart';
import '../services/chat_api_service.dart';
import '../widgets/user_avatar.dart';
import '../screens/public_profile_screen.dart';

import 'package:flutter/material.dart';

import '../core/utils/animated_tap.dart';

import '../core/utils/responsive.dart';
import '../l10n/app_localizations.dart';

class PostCard extends StatefulWidget {
  final BingoPost post;
  final bool inProfile;
  const PostCard(this.post, {super.key, this.inProfile = false});
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final _pending = <int>{};
  @override
  Widget build(BuildContext context) => _buildPost(widget.post);
  void _showNotice(String message) => bingoNotice(context, message);
  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _t(String key) => _l10n.text(key);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _secondarySurface =>
      _isDark ? AppColors.darkField : AppColors.lightField;

  Color get _primaryText => _isDark ? AppColors.darkText : AppColors.lightText;

  Color get _secondaryText =>
      _isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

  Color get _divider => _isDark ? AppColors.darkBorder : AppColors.lightBorder;
  Future<void> _react(BingoPost post, String kind) async {
    if (!_pending.add(post.id)) return;
    final enabled = kind == 'like'
        ? !post.isLiked
        : kind == 'save'
        ? !post.isSaved
        : true;
    try {
      await ChatApiService.request(
        'PUT',
        '/api/posts/${post.id}/$kind',
        body: {'enabled': enabled},
      );
      if (!mounted) {
        ChatApiService.socialChanges.value++;
        return;
      }
      setState(() {
        if (kind == 'like') {
          post.isLiked = enabled;
          post.likes += enabled ? 1 : -1;
        }
        if (kind == 'save') {
          post.isSaved = enabled;
        }
      });
      ChatApiService.socialChanges.value++;
      if (kind != 'like') {
        _showNotice(
          _t(
            kind == 'hide'
                ? 'feedHidden'
                : enabled
                ? 'feedSaved'
                : 'feedRemovedSaved',
          ),
        );
      }
    } catch (_) {
      if (mounted) _showNotice(_t('profileNetworkError'));
    } finally {
      _pending.remove(post.id);
    }
  }

  Widget _buildPost(BingoPost post) {
    final image = ProfileApiService.resolveMediaUrl(post.imageUrl);
    final responsive = Responsive(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: .95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _divider.withValues(alpha: .72), width: .7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              responsive.s(15),
              responsive.s(12),
              responsive.s(10),
              responsive.s(6),
            ),
            child: Row(
              children: [
                AnimatedTap(
                  onTap: widget.inProfile
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PublicProfileScreen(
                              userId: post.userId,
                              fallbackName: post.author,
                            ),
                          ),
                        ),
                  child: UserAvatar(
                    name: post.author,
                    imageUrl: post.avatar,
                    size: 42,
                  ),
                ),
                SizedBox(width: responsive.s(10)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.author,
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: _primaryText,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              post.time,
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                color: _secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Tooltip(
                            message: _t('feedVisibilityPublic'),
                            child: Icon(
                              Icons.public_rounded,
                              color: _secondaryText,
                              size: responsive.s(12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                AnimatedTap(
                  onTap: () => _showPostOptions(post),
                  borderRadius: BorderRadius.circular(30),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Icon(
                      Icons.more_horiz_rounded,
                      color: _secondaryText,
                      size: responsive.s(21),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              responsive.s(16),
              responsive.s(1),
              responsive.s(16),
              responsive.s(9),
            ),
            child: _PostText(post.text, key: ValueKey(post.id)),
          ),
          if (image != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: responsive.s(14)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(responsive.s(13)),
                child: AspectRatio(
                  aspectRatio: post.imageAspectRatio,
                  child: Image.network(
                    image,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: _secondarySurface,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          size: 35,
                          color: _secondaryText,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              responsive.s(15),
              responsive.s(8),
              responsive.s(14),
              responsive.s(9),
            ),
            child: Row(
              children: [
                _postAction(
                  icon: post.isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: _formatCount(post.likes),
                  color: post.isLiked
                      ? Theme.of(context).colorScheme.primary
                      : _primaryText,
                  onTap: () => _react(post, 'like'),
                ),
                SizedBox(width: responsive.s(6)),
                _postAction(
                  icon: Icons.mode_comment_outlined,
                  label: _formatCount(post.commentsCount),
                  onTap: () => _showComments(post),
                ),
                SizedBox(width: responsive.s(6)),
                _postAction(
                  icon: Icons.ios_share_rounded,
                  label: '',
                  onTap: () => shareText(context, post.text),
                ),
                const Spacer(),
                AnimatedTap(
                  onTap: () => _react(post, 'save'),
                  borderRadius: BorderRadius.circular(25),
                  child: Container(
                    width: responsive.s(37),
                    height: responsive.s(34),
                    decoration: BoxDecoration(
                      color: _secondarySurface,
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: Icon(
                      post.isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: post.isSaved
                          ? Theme.of(context).colorScheme.primary
                          : _primaryText,
                      size: responsive.s(18),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _postAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final responsive = Responsive(context);

    return AnimatedTap(
      onTap: onTap,
      borderRadius: BorderRadius.circular(25),
      child: Container(
        height: responsive.s(34),
        padding: EdgeInsets.symmetric(horizontal: responsive.s(10)),
        decoration: BoxDecoration(
          color: _secondarySurface,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color ?? _primaryText, size: responsive.s(18)),
            if (label.isNotEmpty) SizedBox(width: responsive.s(5)),
            if (label.isNotEmpty)
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  color: color ?? _primaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPostOptions(BingoPost post) async {
    final result = await _showActionSheet(
      title: _t('feedPostOptions'),
      actions: [
        BingoAction(
          value: 'save',
          label: post.isSaved ? _t('feedRemoveSaved') : _t('feedSave'),
          icon: post.isSaved
              ? Icons.bookmark_remove_outlined
              : Icons.bookmark_border_rounded,
        ),
        BingoAction(
          value: 'hide',
          label: _t('feedHide'),
          icon: Icons.visibility_off_outlined,
        ),
        BingoAction(
          value: 'report',
          label: _t('feedReport'),
          icon: Icons.flag_outlined,
          destructive: true,
        ),
      ],
    );

    if (!mounted || result == null) return;

    switch (result) {
      case 'save':
        await _react(post, 'save');
        break;
      case 'hide':
        await _react(post, 'hide');
        break;
      case 'report':
        unavailable(context);
        break;
    }
  }

  Future<String?> _showActionSheet({
    required String title,
    required List<BingoAction> actions,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.clear,
      barrierColor: AppColors.scrim,
      builder: (sheetContext) {
        return BingoActionSheet(
          title: title,
          actions: actions,
          isDark: _isDark,
        );
      },
    );
  }

  Future<void> _showComments(BingoPost post) async {
    try {
      final response = await ChatApiService.request(
        'GET',
        '/api/posts/${post.id}/comments',
      );
      if (!mounted) return;
      post.comments
        ..clear()
        ..addAll(
          (response['comments'] as List).map(
            (e) => "${e['name']} · ${e['body']}",
          ),
        );
    } catch (_) {
      if (mounted) _showNotice(_t('profileNetworkError'));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.clear,
      barrierColor: AppColors.scrim,
      builder: (_) {
        return _CommentsSheet(
          l10n: _l10n,
          isDark: _isDark,
          initialComments: List<String>.from(post.comments),
          onSend: (text) async {
            await ChatApiService.request(
              'POST',
              '/api/posts/${post.id}/comments',
              body: {'body': text},
            );
            ChatApiService.socialChanges.value++;
          },
        );
      },
    );
  }

  String _formatCount(int value) {
    if (value >= 1000) {
      final formatted = (value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1);

      final decimalSeparator = _l10n.locale.languageCode == 'en' ? '.' : ',';

      return '${formatted.replaceAll('.', decimalSeparator)}K';
    }

    return value.toString();
  }
}

// ============================================================
// DATA
// ============================================================

class BingoPost {
  static BingoPost fromRow(BuildContext context, dynamic p) {
    final date = DateTime.parse(p['created']).toLocal();
    final dateText = MaterialLocalizations.of(context).formatShortDate(date);
    final time = bingoTime(date);
    return BingoPost(
        id: p['id'],
        userId: p['author'],
        avatar: p['avatar'],
        author: p['name'],
        time: '$dateText · $time',
        text: p['body'],
        likes: p['likes'],
        commentsCount: p['comments'],

        imageUrl: null,
        imageAspectRatio: 1.5,
        isFromFollowing: p['subscribed'] == 1,
      )
      ..isLiked = p['liked'] == 1
      ..isSaved = p['saved'] == 1;
  }

  final String author;
  final int id, userId;
  final String? avatar;
  final String time;
  final String text;

  final String? imageUrl;
  final double imageAspectRatio;

  final List<String> comments = [];

  final bool isFromFollowing;

  int likes;
  int commentsCount;

  bool isLiked = false;
  bool isSaved = false;

  BingoPost({
    required this.author,
    required this.id,
    required this.userId,
    required this.avatar,
    required this.time,
    required this.text,
    required this.likes,
    required this.commentsCount,

    required this.imageUrl,
    required this.imageAspectRatio,

    required this.isFromFollowing,
  });
}

class _CommentsSheet extends StatefulWidget {
  final AppLocalizations l10n;
  final bool isDark;
  final List<String> initialComments;
  final Future<void> Function(String) onSend;

  const _CommentsSheet({
    required this.l10n,
    required this.isDark,
    required this.initialComments,
    required this.onSend,
  });

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  late final TextEditingController _controller;
  late final List<String> _comments;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController();
    _comments = List<String>.from(widget.initialComments);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _pending = false;
  Future<void> _send() async {
    final draft = _controller.text, value = draft.trim();
    if (value.isEmpty || _pending) return;
    if (value.length > 5000) {
      bingoNotice(context, widget.l10n.text('commentTooLong'));
      return;
    }
    _pending = true;
    try {
      await widget.onSend(value);
      if (!mounted) return;
      setState(() => _comments.add('${widget.l10n.text('bingoYou')} · $value'));
      if (_controller.text == draft) _controller.clear();
    } catch (_) {
      if (mounted) {
        bingoNotice(context, widget.l10n.text('profileNetworkError'));
      }
    } finally {
      _pending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final background = widget.isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;

    final fieldBackground = widget.isDark
        ? AppColors.darkField
        : AppColors.lightField;

    final primary = widget.isDark ? AppColors.darkText : AppColors.lightText;

    final secondary = widget.isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.64,
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            11,
            18,
            MediaQuery.viewInsetsOf(context).bottom + 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondary.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 19),
              Text(
                widget.l10n.text('feedCommentsTitle'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
              const SizedBox(height: 15),
              Expanded(
                child: _comments.isEmpty
                    ? Center(
                        child: Text(
                          widget.l10n.text('feedCommentsEmpty'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            color: secondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        itemCount: _comments.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: fieldBackground,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _comments[index],
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.4,
                                      color: primary,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: widget.l10n.text('reply'),
                                  onPressed: () => unavailable(context),
                                  icon: const Icon(
                                    Icons.reply_rounded,
                                    size: 19,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLength: 5000,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        color: primary,
                      ),
                      decoration: InputDecoration(
                        hintText: widget.l10n.text('feedCommentHint'),
                        hintStyle: TextStyle(
                          fontFamily: 'Montserrat',
                          color: secondary,
                          fontSize: 12,
                        ),
                        filled: true,
                        fillColor: fieldBackground,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 7),
                  AnimatedTap(
                    onTap: _send,
                    borderRadius: BorderRadius.circular(40),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: fieldBackground,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.send_rounded, color: primary, size: 19),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PostText extends StatefulWidget {
  const _PostText(this.text, {super.key});
  final String text;
  @override
  State<_PostText> createState() => _PostTextState();
}

class _PostTextState extends State<_PostText> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 15,
      height: 1.4,
      color: Theme.of(context).colorScheme.onSurface,
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final painter = TextPainter(
          text: TextSpan(
            text: widget.text,
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          maxLines: 7,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: bounds.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.text,
              style: style,
              maxLines: expanded || !long ? null : 7,
              overflow: expanded || !long
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
            ),
            if (long)
              TextButton(
                onPressed: () => setState(() => expanded = !expanded),
                child: Text(
                  AppLocalizations.of(context)
                      .text(expanded ? 'bingoLess' : 'bingoMore'),
                ),
              ),
          ],
        );
      },
    );
  }
}

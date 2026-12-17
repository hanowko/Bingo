import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import '../services/app_update.dart';

class UpdateBanner extends StatefulWidget {
  final Widget child;
  final Future<AppUpdate?> Function() check;
  const UpdateBanner({
    super.key,
    required this.child,
    this.check = AppUpdate.check,
  });

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner>
    with WidgetsBindingObserver {
  AppUpdate? _update;
  Timer? _timer;
  bool _checking = false, _failed = false, _opening = false;
  DateTime? _last;
  static const interval = Duration(minutes: 15);
  String _key(AppUpdate update) => 'update_later_${update.build}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => _check());
    unawaited(_check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking ||
        (_last != null &&
            DateTime.now().difference(_last!) < const Duration(minutes: 5))) {
      return;
    }
    _checking = true;
    _last = DateTime.now();
    try {
      var next = await widget.check();
      if (next != null) {
        final prefs = await SharedPreferences.getInstance();
        if ((prefs.getInt(_key(next)) ?? 0) >
            DateTime.now().millisecondsSinceEpoch) {
          next = null;
        }
      }
      if (mounted && next?.build != _update?.build) {
        setState(() {
          _update = next;
          _failed = false;
        });
      }
    } catch (_) {
      // Neither a network outage nor GitHub throttling should interrupt Bingo.
    } finally {
      _checking = false;
    }
  }

  Future<void> _later(AppUpdate update) async {
    setState(() => _update = null);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _key(update),
        DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch,
      );
    } catch (_) {
      // The banner is still dismissed for the current check.
    }
  }

  Future<void> _open(AppUpdate update) async {
    setState(() => _opening = true);
    var opened = false;
    try {
      opened = await launchUrl(
        update.url,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      opened = false;
    } finally {
      if (mounted) {
        setState(() {
          _opening = false;
          _failed = !opened;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = _update;
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (update != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              minimum: const EdgeInsets.all(12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Material(
                    elevation: 8,
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 6, 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: AppColors.accentGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.all(9),
                                  child: Icon(
                                    Icons.system_update_rounded,
                                    color: AppColors.onAccent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    strings.text(
                                      'updateAvailable',
                                      args: {'version': ' ()'},
                                    ),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: strings.text('updateLater'),
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => _later(update),
                              ),
                            ],
                          ),
                          if (_failed)
                            Text(
                              strings.text('updateFailed'),
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          OverflowBar(
                            alignment: MainAxisAlignment.end,
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () => _later(update),
                                child: Text(strings.text('updateLater')),
                              ),
                              FilledButton(
                                onPressed: _opening
                                    ? null
                                    : () => _open(update),
                                child: Text(strings.text('updateNow')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

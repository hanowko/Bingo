import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'update_panel.dart';
import '../l10n/app_localizations.dart';

import '../services/app_update.dart';

class UpdateBanner extends StatefulWidget {
  static Future<void> checkNow(BuildContext context) async {
    await context.findAncestorStateOfType<_UpdateBannerState>()?._check(
      manual: context,
    );
  }

  final GlobalKey<NavigatorState>? navigatorKey;
  final Widget child;
  final Future<AppUpdate?> Function() check;
  const UpdateBanner({
    super.key,
    this.navigatorKey,
    required this.child,
    this.check = AppUpdate.check,
  });

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner>
    with WidgetsBindingObserver {
  Timer? _timer;
  int? _dismissed;
  bool _checking = false;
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_check());
    });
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

  Future<void> _check({BuildContext? manual}) async {
    if (_checking ||
        (manual == null &&
            _last != null &&
            DateTime.now().difference(_last!) < const Duration(minutes: 5))) {
      return;
    }
    _checking = true;
    _last = DateTime.now();
    try {
      var next = await widget.check();
      if (!mounted) return;
      if (manual != null && manual.mounted && next == null) {
        ScaffoldMessenger.of(manual).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(manual).text('bingoCurrent')),
          ),
        );
      }
      if (next != null && manual == null) {
        if (_dismissed == next.build) return;
        final prefs = await SharedPreferences.getInstance();
        if ((prefs.getInt(_key(next)) ?? 0) >
            DateTime.now().millisecondsSinceEpoch) {
          next = null;
        }
      }
      if (!mounted || next == null) return;
      final target =
          widget.navigatorKey?.currentState?.overlay?.context ?? context;
      if (!target.mounted || Navigator.maybeOf(target) == null) return;
      final update = next;
      FocusManager.instance.primaryFocus?.unfocus();
      final later = await showModalBottomSheet<bool>(
        context: target,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: .68),
        constraints: const BoxConstraints(maxWidth: 520),
        builder: (_) => UpdatePanel(update: update),
      );
      _dismissed = update.build;
      if (later != true) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _key(update),
        DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch,
      );
    } catch (_) {
      if (manual != null && manual.mounted) {
        ScaffoldMessenger.of(manual).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(manual).text('bingoCheckFailed')),
          ),
        );
      }
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

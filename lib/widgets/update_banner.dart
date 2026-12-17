import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'update_panel.dart';

import '../services/app_update.dart';

class UpdateBanner extends StatefulWidget {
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
      if (!mounted || next == null) return;
      final target =
          widget.navigatorKey?.currentState?.overlay?.context ?? context;
      if (!target.mounted || Navigator.maybeOf(target) == null) return;
      final update = next;
      FocusManager.instance.primaryFocus?.unfocus();
      await showModalBottomSheet<void>(
        context: target,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: .68),
        constraints: const BoxConstraints(maxWidth: 520),
        builder: (_) => UpdatePanel(update: update),
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _key(update),
        DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch,
      );
    } catch (_) {
      // Keep the app usable offline.
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

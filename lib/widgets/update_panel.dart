import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import '../services/app_update.dart';

enum _Stage {
  offer,
  downloading,
  checking,
  ready,
  permission,
  failed,
  installFailed,
}

class UpdatePanel extends StatefulWidget {
  final AppUpdate update;
  const UpdatePanel({super.key, required this.update});

  @override
  State<UpdatePanel> createState() => _UpdatePanelState();
}

class _UpdatePanelState extends State<UpdatePanel> with WidgetsBindingObserver {
  static const channel = MethodChannel('bingo/updates');
  _Stage stage = _Stage.offer;
  int received = 0, attempt = 0;
  bool opening = false;
  bool awaitingSettings = false;
  bool get downloading =>
      stage == _Stage.downloading || stage == _Stage.checking;
  AppUpdate get update => widget.update;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    channel.setMethodCallHandler((call) async {
      if (mounted && downloading && call.method == 'progress') {
        setState(() {
          received = (call.arguments as int).clamp(0, update.size);
          if (received == update.size) stage = _Stage.checking;
        });
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    channel.setMethodCallHandler(null);
    if (downloading) unawaited(channel.invokeMethod<void>('cancel'));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && awaitingSettings && !opening) {
      awaitingSettings = false;
      unawaited(install());
    }
  }

  Future<void> start() async {
    if (downloading || opening) return;
    if (stage == _Stage.permission ||
        stage == _Stage.ready ||
        stage == _Stage.installFailed) {
      await install(settings: stage == _Stage.permission);
      return;
    }
    final id = ++attempt;
    setState(() {
      received = 0;
      stage = _Stage.downloading;
    });
    try {
      final ok = await channel.invokeMethod<bool>('download', {
        'url': update.url.toString(),
        'size': update.size,
        'digest': update.digest,
        'build': update.build,
      });
      if (!mounted || id != attempt || !downloading) return;
      if (ok != true) {
        setState(() => stage = _Stage.failed);
        return;
      }
      setState(() => stage = _Stage.ready);
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        await install();
      }
    } catch (_) {
      if (mounted && id == attempt && downloading) {
        setState(() => stage = _Stage.failed);
      }
    }
  }

  Future<void> install({bool settings = false}) async {
    if (opening) return;
    setState(() => opening = true);
    awaitingSettings = settings;
    try {
      final result = await channel.invokeMethod<String>('install', {
        'settings': settings,
      });
      if (!mounted) return;
      awaitingSettings = settings && result == 'permission';
      stage = switch (result) {
        'permission' => _Stage.permission,
        'opened' => _Stage.ready,
        'missing' => _Stage.failed,
        _ => _Stage.installFailed,
      };
    } catch (_) {
      awaitingSettings = false;
      stage = _Stage.installFailed;
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context).text;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = theme.colorScheme.onSurface;
    final accent = dark ? AppColors.lavender : AppColors.violet;
    final mb = t('updateMB');
    String amount(int n) => (n / 1048576).toStringAsFixed(1);
    final fraction = received / update.size;
    final label = switch (stage) {
      _Stage.offer => 'updateNow',
      _Stage.permission => 'updateSettings',
      _Stage.ready => 'updateInstall',
      _Stage.failed || _Stage.installFailed => 'chatsRetry',
      _Stage.checking => 'updateChecking',
      _Stage.downloading => 'updateLoading',
    };
    final detail = switch (stage) {
      _Stage.permission => 'updatePermission',
      _Stage.failed => 'updateFailed',
      _Stage.installFailed => 'updateInstallFailed',
      _Stage.ready => 'updateReady',
      _ => 'updateSubtitle',
    };
    return Material(
      color: dark ? const Color(0xFF222229) : theme.colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(19, 9, 19, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: .28),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 24),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Icon(Icons.sync_rounded, size: 46, color: accent),
                  ),
                  Positioned(
                    right: -3,
                    bottom: -3,
                    child: Icon(
                      stage == _Stage.ready
                          ? Icons.verified_user_rounded
                          : Icons.shield_outlined,
                      size: 30,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                t('updateTitle'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t(detail),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: ink.withValues(alpha: .78),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Bingo ${update.version} (${update.build}) · ${amount(update.size)} $mb',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 22),
              if (downloading) ...[
                LinearProgressIndicator(
                  value: stage == _Stage.checking ? null : fraction,
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(8),
                  color: accent,
                  backgroundColor: accent.withValues(alpha: .15),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  children: [
                    Text(
                      stage == _Stage.checking
                          ? t(label)
                          : '${amount(received)} / ${amount(update.size)} $mb',
                    ),
                    Text(
                      '${(fraction * 100).floor()}%',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ] else
                _button(
                  t(label),
                  opening ? null : start,
                  AppColors.violet,
                  AppColors.onAccent,
                ),
              const SizedBox(height: 12),
              _button(
                t(downloading ? 'updateCancel' : 'updateLater'),
                opening
                    ? null
                    : () {
                        if (downloading) {
                          attempt++;
                          setState(() => stage = _Stage.offer);
                          unawaited(channel.invokeMethod<void>('cancel'));
                          return;
                        }
                        Navigator.of(context).pop();
                      },
                dark ? const Color(0xFF42424F) : AppColors.lightField,
                ink,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(
    String label,
    VoidCallback? press,
    Color background,
    Color foreground,
  ) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: press,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
  );
}

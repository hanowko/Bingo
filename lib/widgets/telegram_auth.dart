import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/api_service.dart';

class TelegramBotButton extends StatelessWidget {
  const TelegramBotButton({super.key});
  static const channel = MethodChannel('bingo/telegram');
  static const link = 'https://t.me/BingoAuthBot';

  Future<void> _open(BuildContext context) async {
    FocusScope.of(context).unfocus();
    try {
      if (await channel.invokeMethod<bool>('openBot') == true) return;
    } on PlatformException {
      // Offer a copyable public link if no app can handle the intent.
    } on MissingPluginException {
      // The native shortcut is only available on Android.
    }
    if (!context.mounted) return;
    final t = AppLocalizations.of(context).text;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(t('tgOpenManually')),
        content: const SelectableText(link),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: link));
              if (dialog.mounted) Navigator.pop(dialog);
            },
            child: Text(t('tgCopy')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => _open(context),
    icon: const Icon(Icons.telegram, size: 23),
    label: const Text('@BingoAuthBot'),
    style: TextButton.styleFrom(
      foregroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xff79ceff)
          : const Color(0xff066998),
    ),
  );
}

class CodeActions extends StatefulWidget {
  const CodeActions({
    super.key,
    required this.telegram,
    required this.busy,
    required this.onResend,
    required this.sentAt,
  });
  final bool telegram;
  final bool busy;
  final Future<void> Function() onResend;
  final DateTime sentAt;

  @override
  State<CodeActions> createState() => _CodeActionsState();
}

class _CodeActionsState extends State<CodeActions> {
  Timer? timer;
  int get seconds {
    final remaining = widget.sentAt
        .add(const Duration(seconds: 60))
        .difference(DateTime.now());
    return remaining.isNegative ? 0 : (remaining.inMilliseconds / 1000).ceil();
  }

  void _start() {
    timer?.cancel();
    if (seconds <= 0) return;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (seconds <= 0) t.cancel();
      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(CodeActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sentAt != widget.sentAt) _start();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context).text;
    final left = seconds;
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        if (widget.telegram) const TelegramBotButton(),
        TextButton(
          onPressed: widget.busy || left > 0 ? null : widget.onResend,
          child: Text(
            left > 0
                ? t('tgRetryIn', args: {'seconds': '$left'})
                : t('tgResend'),
          ),
        ),
      ],
    );
  }
}

class TelegramLogin extends StatefulWidget {
  const TelegramLogin({
    super.key,
    required this.initialPhone,
    this.request,
    this.verify,
  });
  final String initialPhone;
  final Future<void> Function(String)? request;
  final Future<void> Function(String, String)? verify;
  @override
  State<TelegramLogin> createState() => _TelegramLoginState();
}

class _TelegramLoginState extends State<TelegramLogin> {
  late final phone = TextEditingController(text: widget.initialPhone);
  final code = TextEditingController();
  DateTime? sent;
  String? error;
  bool busy = false;

  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> _submit({bool resend = false}) async {
    if (busy) return;
    final l10n = AppLocalizations.of(context);
    final number = phone.text.replaceAll(RegExp(r'[()\s-]'), '');
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(number)) {
      setState(() => error = l10n.text('registrationPhoneInvalidError'));
      return;
    }
    final asking = sent == null || resend;
    if (!asking && code.text.length != 6) {
      setState(() => error = l10n.text('registrationCodeLengthError'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (asking) {
        await (widget.request?.call(number) ??
            ApiService.startLogin(identifier: number));
        if (!mounted) return;
        code.clear();
        setState(() => sent = DateTime.now());
      } else {
        await (widget.verify?.call(number, code.text) ??
            ApiService.verifyLogin(identifier: number, code: code.text));
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => error = ApiService.errorMessage(
            e,
            english: l10n.locale.languageCode == 'en',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = l10n.text(
            asking
                ? 'registrationSendCodeFailed'
                : 'registrationVerifyCodeFailed',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context).text;
    final otp = sent != null;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          children: [
            const Icon(Icons.telegram, color: Color(0xff219bd6), size: 72),
            const SizedBox(height: 18),
            Text(
              t(otp ? 'tgCode' : 'tgLogin'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              t(otp ? 'tgExisting' : 'registrationCodeWillSendPhone'),
              textAlign: TextAlign.center,
            ),
            if (!otp) const TelegramBotButton(),
            if (otp)
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        sent = null;
                        error = null;
                        code.clear();
                      }),
                child: Text(
                  '${phone.text} · ${t('registrationChangeContact')}',
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              key: ValueKey(otp),
              controller: otp ? code : phone,
              enabled: !busy,
              autofocus: otp,
              keyboardType: otp ? TextInputType.number : TextInputType.phone,
              autofillHints: otp
                  ? const [AutofillHints.oneTimeCode]
                  : const [AutofillHints.telephoneNumber],
              inputFormatters: otp
                  ? [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ]
                  : null,
              onSubmitted: (_) => _submit(),
              onChanged: (_) {
                if (error != null) setState(() => error = null);
              },
              decoration: InputDecoration(
                prefixIcon: Icon(
                  otp ? Icons.password_rounded : Icons.phone_outlined,
                ),
                labelText: t(otp ? 'registrationCodeHint' : 'tgPhone'),
                errorText: error,
                errorMaxLines: 5,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
              onPressed: busy ? null : () => _submit(),
              child: busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(t(otp ? 'logIn' : 'registrationEnterCode')),
            ),
            if (otp)
              CodeActions(
                telegram: true,
                busy: busy,
                sentAt: sent!,
                onResend: () => _submit(resend: true),
              ),
          ],
        ),
      ),
    );
  }
}

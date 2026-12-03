import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';

/// "Resend code", available [cooldown] after the last code was sent.
///
/// The countdown starts when the button appears (a code was just sent) and
/// restarts on every tap. The countdown is temporary UI state, so it lives
/// here rather than in a Bloc.
class ResendCodeButton extends StatefulWidget {
  const ResendCodeButton({
    super.key,
    required this.onResend,
    this.isLoading = false,
    this.cooldown = const Duration(seconds: 60),
  });

  final VoidCallback onResend;
  final bool isLoading;
  final Duration cooldown;

  @override
  State<ResendCodeButton> createState() => _ResendCodeButtonState();
}

class _ResendCodeButtonState extends State<ResendCodeButton> {
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _secondsLeft = widget.cooldown.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  void _resend() {
    widget.onResend();
    setState(_startCountdown);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final waiting = _secondsLeft > 0;
    return TextButton(
      onPressed: waiting || widget.isLoading ? null : _resend,
      child: Text(
        waiting ? l10n.authResendCodeIn(_secondsLeft) : l10n.authResendCode,
      ),
    );
  }
}

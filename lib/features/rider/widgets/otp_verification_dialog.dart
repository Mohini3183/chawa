import 'package:flutter/cupertino.dart';

import '../../../app/theme/app_colors.dart';

/// C36: OTP Verification Dialog (Polished to Apple HIG)
/// Forces the rider to enter the code provided by the customer at the door.
class OtpVerificationDialog extends StatefulWidget {
  final String expectedOtp;

  const OtpVerificationDialog({super.key, required this.expectedOtp});

  static Future<bool?> show(BuildContext context, String expectedOtp) {
    return showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => OtpVerificationDialog(expectedOtp: expectedOtp),
    );
  }

  @override
  State<OtpVerificationDialog> createState() => _OtpVerificationDialogState();
}

class _OtpVerificationDialogState extends State<OtpVerificationDialog> {
  final _controller = TextEditingController();
  bool _hasError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _verify() {
    if (_controller.text.trim() == widget.expectedOtp) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _hasError = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Doorstep Verification'),
      content: Padding(
        padding: const EdgeInsets.only(top: 10.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ask the customer for their 6-digit delivery security PIN.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            CupertinoTextField(
              controller: _controller,
              placeholder: '6-Digit PIN',
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              style: const TextStyle(
                fontSize: 18,
                letterSpacing: 4,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_hasError)
              const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: Text(
                  'Invalid PIN. Please try again.',
                  style: TextStyle(
                    color: AppColors.destructive,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: _verify,
          child: const Text('Verify & Deliver'),
        ),
      ],
    );
  }
}

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import '../../../app/theme/app_colors.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C33: Apple HIG Daily Rewards Check-in Widget
///
/// Engages customers daily with an authentic retail reward experience.
/// Users check in to receive Chawa Coins and exclusive discount vouchers.
class DailyCheckInWidget extends StatefulWidget {
  const DailyCheckInWidget({super.key});

  @override
  State<DailyCheckInWidget> createState() => _DailyCheckInWidgetState();
}

class _DailyCheckInWidgetState extends State<DailyCheckInWidget> {
  int _coins = 0;
  bool _canCheckIn = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCoins();
  }

  Future<void> _loadCoins() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        final coins = data['chawaCoins'] as int? ?? 0;
        final lastCheckInTimestamp = data['lastCheckIn'] as Timestamp?;

        bool canCheckIn = true;
        if (lastCheckInTimestamp != null) {
          final lastCheckInDate = lastCheckInTimestamp.toDate();
          final now = DateTime.now();
          if (lastCheckInDate.year == now.year &&
              lastCheckInDate.month == now.month &&
              lastCheckInDate.day == now.day) {
            canCheckIn = false;
          }
        }

        if (mounted) {
          setState(() {
            _coins = coins;
            _canCheckIn = canCheckIn;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openDailyRewardDialog() {
    // Generate reward
    final rewards = [
      {'coins': 25, 'title': '25 Chawa Coins!', 'voucher': 'CHAWA25'},
      {'coins': 50, 'title': '50 Chawa Coins!', 'voucher': 'SUPER50'},
      {'coins': 100, 'title': '100 Chawa Coins!', 'voucher': 'MEGA100'},
      {'coins': 30, 'title': '30 Coins + Free Delivery Voucher!', 'voucher': 'FREEDEL'},
    ];
    final selected = rewards[Random().nextInt(rewards.length)];
    final wonCoins = selected['coins'] as int;
    final wonTitle = selected['title'] as String;
    final wonVoucherCode = selected['voucher'] as String;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _DailyRewardDialog(
        coins: wonCoins,
        title: wonTitle,
        voucherCode: wonVoucherCode,
        onCollect: () async {
          Navigator.pop(ctx);
          final user = FirebaseAuth.instance.currentUser;
          if (user == null || user.isAnonymous) return;

          final newCoins = _coins + wonCoins;
          await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
            'chawaCoins': newCoins,
            'lastCheckIn': FieldValue.serverTimestamp(),
          });

          if (mounted) {
            setState(() {
              _coins = newCoins;
              _canCheckIn = false;
            });
            ChawaSnackbar.show(context, message: '+$wonCoins Chawa Coins added to your wallet!');
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const SizedBox.shrink();

    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.6),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.stars_rounded,
              color: AppColors.accent,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Reward',
                  style: TextStyle(
                    color: context.colors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$_coins Chawa Coins available',
                  style: TextStyle(
                    color: context.colors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (_canCheckIn)
            FilledButton(
              onPressed: _openDailyRewardDialog,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Claim',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: context.colors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Claimed',
                    style: TextStyle(
                      color: context.colors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DailyRewardDialog extends StatelessWidget {
  final int coins;
  final String title;
  final String voucherCode;
  final VoidCallback onCollect;

  const _DailyRewardDialog({
    required this.coins,
    required this.title,
    required this.voucherCode,
    required this.onCollect,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: context.colors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            // Icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.stars_rounded,
                color: AppColors.accent,
                size: 38,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Daily Reward Claimed!',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 19,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: context.colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            // Apple Wallet Voucher Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.colors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: context.colors.border.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'EXCLUSIVE VOUCHER',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    voucherCode,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: voucherCode));
                      HapticFeedback.lightImpact();
                      ChawaSnackbar.show(context, message: 'Voucher code copied to clipboard!');
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.copy_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Copy Code',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Collect CTA
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onCollect,
                child: const Text(
                  'Collect Reward',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

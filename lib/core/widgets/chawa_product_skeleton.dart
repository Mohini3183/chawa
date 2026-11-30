import 'package:flutter/material.dart';
import '../../app/theme/app_spacing.dart';
import 'chawa_skeleton.dart';

class ChawaProductSkeletonCard extends StatelessWidget {
  const ChawaProductSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          flex: 4,
          child: ChawaSkeleton(
            width: double.infinity,
            height: double.infinity,
            borderRadius: AppSpacing.cardRadius,
          ),
        ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ChawaSkeleton(width: double.infinity, height: 14),
                const SizedBox(height: 4),
                const ChawaSkeleton(width: 80, height: 14),
                const Spacer(),
                const ChawaSkeleton(width: 60, height: 18),
                const SizedBox(height: 4),
                Row(
                  children: const [
                    ChawaSkeleton(width: 40, height: 12),
                    Spacer(),
                    ChawaSkeleton(width: 40, height: 12),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

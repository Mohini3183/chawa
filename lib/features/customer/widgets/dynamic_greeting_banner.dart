import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/theme_provider.dart';
import '../../../core/services/sound_service.dart';

class GreetingInfo {
  final String title;
  final String banglaTag;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;

  const GreetingInfo({
    required this.title,
    required this.banglaTag,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
  });

  static GreetingInfo forHour(int hour, {String? userName}) {
    final nameSuffix =
        (userName != null && userName.trim().isNotEmpty) ? ', ${userName.trim().split(' ').first}' : '';

    if (hour >= 5 && hour < 12) {
      return GreetingInfo(
        title: 'Good Morning$nameSuffix!',
        banglaTag: 'শুভ সকাল',
        subtitle: 'Start your day with fresh arrivals & verified store deals.',
        icon: Icons.wb_sunny_rounded,
        gradientColors: const [Color(0xFF059669), Color(0xFF0D9488)],
      );
    } else if (hour >= 12 && hour < 17) {
      return GreetingInfo(
        title: 'Good Afternoon$nameSuffix!',
        banglaTag: 'শুভ দুপুর',
        subtitle: 'Midday flash drops & trending authentic picks are live.',
        icon: Icons.light_mode_rounded,
        gradientColors: const [Color(0xFF2563EB), Color(0xFF0891B2)],
      );
    } else if (hour >= 17 && hour < 21) {
      return GreetingInfo(
        title: 'Good Evening$nameSuffix!',
        banglaTag: 'শুভ সন্ধ্যা',
        subtitle: 'Unwind and explore curated evening collections.',
        icon: Icons.wb_twilight_rounded,
        gradientColors: const [Color(0xFF7C3AED), Color(0xFF4F46E5)],
      );
    } else {
      return GreetingInfo(
        title: 'Late Night Cravings$nameSuffix?',
        banglaTag: 'রাতের বিশেষ অফার',
        subtitle: 'Night-owl exclusive discounts from verified sellers.',
        icon: Icons.nightlight_round,
        gradientColors: const [Color(0xFF1E293B), Color(0xFF334155)],
      );
    }
  }
}

/// Feature #8: Dynamic Greetings and Time-of-Day Banner
class DynamicGreetingBanner extends ConsumerWidget {
  final String? userName;
  final int? overrideHour;

  const DynamicGreetingBanner({
    super.key,
    this.userName,
    this.overrideHour,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hour = overrideHour ?? DateTime.now().hour;
    final info = GreetingInfo.forHour(hour, userName: userName);
    final currentAccent = ref.watch(accentThemeProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: info.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: info.gradientColors.first.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              info.icon,
              color: Colors.amberAccent.shade100,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        info.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        info.banglaTag,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  info.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Switch Accent (${currentAccent.label})',
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                SoundService.playTap(ref);
                final values = ChawaAccentTheme.values;
                final nextIndex = (values.indexOf(currentAccent) + 1) % values.length;
                ref.read(accentThemeProvider.notifier).setAccent(values[nextIndex]);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: currentAccent.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.palette_outlined,
                      color: Colors.white,
                      size: 13,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


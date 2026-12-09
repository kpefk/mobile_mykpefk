import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/change_banner.dart';
import '../../schedule/application/schedule_providers.dart';
import '../../schedule/domain/schedule_changes.dart';

/// `ChangeBanner` на головній (75:3429 / 78:4261): найближчі зміни з
/// `/schedule/me` на 7 днів. Немає змін або розклад недоступний — нічого.
class HomeChangeBanner extends ConsumerWidget {
  const HomeChangeBanner({super.key, this.teacher = false});

  final bool teacher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(upcomingScheduleProvider).value;
    if (schedule == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final info = homeChangeBanner(schedule, now, teacher: teacher);
    if (info == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s6),
      child: ChangeBanner(
        title: info.title,
        description: info.description,
        icon: info.substitution ? LucideIcons.userPlus : LucideIcons.calendar,
        onTap: () => context.go(
          Uri(
            path: Routes.schedule,
            queryParameters: {'date': AppDateFormat.isoDate(info.date)},
          ).toString(),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../app/theme_mode.dart';
import '../../../core/config/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/profile_field.dart';
import '../../../core/widgets/role_badge.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/theme_segmented_control.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../security/presentation/security_screen.dart'
    show showGoogleAccountInfo;
import '../application/profile_providers.dart';
import '../domain/profile.dart';

/// Версія для підпису внизу профілю.
const appVersionLabel = appVersion;

/// «Main / Профіль»: шапка з аватаром і роллю, навчальні дані, тема
/// оформлення, акаунт і вихід.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _loggingOut = false;

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    try {
      await ref.read(sessionProvider.notifier).logout();
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _loggingOut = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: const MainAppBar(title: 'Профіль'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(profileProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            ...profile.when(
              skipLoadingOnRefresh: true,
              loading: () => const [LoadingView()],
              error: (e, _) => [
                MessageView.error(
                  e,
                  onRetry: () => ref.invalidate(profileProvider),
                ),
              ],
              data: (p) => [
                _Header(profile: p),
                ..._study(p),
                const SizedBox(height: AppSpace.s6),
              ],
            ),
            const SectionHeader(title: 'Тема оформлення'),
            const SizedBox(height: AppSpace.s3),
            ThemeSegmentedControl(
              value: ref.watch(themeModeProvider),
              onChanged: ref.read(themeModeProvider.notifier).set,
            ),
            const SizedBox(height: AppSpace.s6),
            const SectionHeader(title: 'Акаунт'),
            const SizedBox(height: AppSpace.s3),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s1,
              ),
              child: Column(
                children: [
                  NavListItem(
                    icon: LucideIcons.shieldCheck,
                    label: 'Безпека',
                    value: switch (profile.value?.twoFactorOn) {
                      true => '2FA увімкнено',
                      false => '2FA вимкнено',
                      null => null,
                    },
                    onTap: () => context.push(Routes.securitySettings),
                  ),
                  NavListItem(
                    icon: LucideIcons.lock,
                    label: 'Змінити пароль',
                    onTap: () => context.push(Routes.changePassword),
                  ),
                  NavListItem(
                    icon: LucideIcons.bell,
                    label: 'Сповіщення',
                    onTap: () => context.push(Routes.notificationSettings),
                  ),
                  NavListItem(
                    iconWidget: SvgPicture.asset(
                      'assets/brand/google-g.svg',
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        c.foreground,
                        BlendMode.srcIn,
                      ),
                    ),
                    label: 'Google-акаунт',
                    onTap: () => showGoogleAccountInfo(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            _loggingOut
                ? const LoadingView(padding: EdgeInsets.all(AppSpace.s3))
                : NavListItem(
                    icon: LucideIcons.doorOpen,
                    label: 'Вийти з акаунта',
                    tone: NavListItemTone.destructive,
                    chevron: false,
                    onTap: _logout,
                  ),
            const SizedBox(height: AppSpace.s6),
            Text(
              'MyKPEFK $appVersionLabel · ВСП КПЕФК ЛНТУ',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: c.mutedForeground),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _study(Profile p) {
    final s = p.student;
    final fields = <(String, String?)>[
      if (s != null) ...[
        ('Навчальна група', s.groupName),
        ('Курс', s.courseName),
        ('Спеціальність', s.studyProgramName),
        ('Форма навчання', s.educationFormName),
        ('Освітній рівень', s.qualificationGroupName),
      ] else
        ('Посада', p.teacherPosition),
    ].where((f) => f.$2 != null).toList();
    if (fields.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpace.s6),
      SectionHeader(title: s != null ? 'Навчання' : 'Робота'),
      const SizedBox(height: AppSpace.s3),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s3,
          children: [
            for (final (label, value) in fields)
              ProfileField(label: label, value: value!),
          ],
        ),
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (label, tone) = roleBadgeOf(profile.role);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s5,
      ),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        spacing: AppSpace.s3,
        children: [
          AppAvatar(
            initials: AppAvatar.initialsOf(profile.displayName),
            size: 72,
          ),
          Text(
            profile.displayName,
            textAlign: TextAlign.center,
            style: AppText.h2.copyWith(color: c.foreground),
          ),
          Text(
            profile.email,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: c.mutedForeground),
          ),
          RoleBadge(label: label, tone: tone),
        ],
      ),
    );
  }
}

/// Підпис і тон `RoleBadge` для ролі бекенду.
(String, RoleBadgeTone) roleBadgeOf(UserRole role) => switch (role) {
  UserRole.student => ('Студент', RoleBadgeTone.student),
  UserRole.teacher => ('Викладач', RoleBadgeTone.teacher),
  UserRole.scheduleDispatcher => ('Диспетчер розкладу', RoleBadgeTone.admin),
  UserRole.headOfDepartment => ('Завідувач відділення', RoleBadgeTone.admin),
  UserRole.deputyDirector => ('Заступник директора', RoleBadgeTone.admin),
  UserRole.director => ('Директор', RoleBadgeTone.admin),
  UserRole.administrator => ('Адміністратор', RoleBadgeTone.admin),
  UserRole.unknown => ('Користувач', RoleBadgeTone.admin),
};

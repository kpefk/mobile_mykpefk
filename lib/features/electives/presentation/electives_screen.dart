import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../../core/widgets/state_views.dart';
import '../application/electives_providers.dart';
import '../domain/elective.dart';

/// «Вибіркові дисципліни» студента (`/electives`): блоки вибору на
/// поточний і наступний навчальний рік, мій вибір і його зміна в межах
/// вікна вибору (OPEN — обрати/змінити, LATE — лише обрати, CLOSED — перегляд).
class ElectivesScreen extends ConsumerStatefulWidget {
  const ElectivesScreen({super.key});

  @override
  ConsumerState<ElectivesScreen> createState() => _ElectivesScreenState();
}

class _ElectivesScreenState extends ConsumerState<ElectivesScreen> {
  late String _year = ref.read(electiveYearsProvider).initial;
  String? _busySeason;

  Future<void> _pick(ElectiveBlockView view, ElectiveOffering o) async {
    final change = view.selection != null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(change ? 'Змінити вибір?' : 'Обрати дисципліну?'),
        content: Text(
          change
              ? '«${view.selection!.componentName}» буде скасовано, '
                    'натомість обрано «${o.component.name}».'
              : '«${o.component.name}» — ${view.season.blockName}. Змінити '
                    'вибір можна, доки вікно вибору відкрите.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(change ? 'Змінити' : 'Обрати'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busySeason = view.season.id);
    String message;
    try {
      await ref.read(electiveActionsProvider).pick(view, o.component.id);
      message = 'Вибір збережено: «${o.component.name}»';
    } on Object catch (e) {
      message = errorMessageOf(e);
    }
    ref.invalidate(electiveBlocksProvider(_year));
    if (!mounted) return;
    setState(() => _busySeason = null);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final years = ref.watch(electiveYearsProvider);
    final blocks = ref.watch(electiveBlocksProvider(_year));
    return Scaffold(
      appBar: TopBar(
        title: 'Вибіркові дисципліни',
        onBack: () => backOrHome(context),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(electiveBlocksProvider(_year).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            AppSegmentedControl<String>(
              segments: [
                for (final y in [years.current, years.next])
                  Segment(value: y, label: AcademicCalendar.displayYear(y)),
              ],
              selected: _year,
              onChanged: (y) => setState(() => _year = y),
            ),
            const SizedBox(height: AppSpace.s4),
            ...blocks.when(
              skipLoadingOnRefresh: true,
              loading: () => const [LoadingView()],
              error: (e, _) => [
                MessageView.error(
                  e,
                  onRetry: () => ref.invalidate(electiveBlocksProvider(_year)),
                ),
              ],
              data: (views) => views.isEmpty
                  ? [
                      MessageView(
                        icon: LucideIcons.bookMarked,
                        title: 'Блоків вибору немає',
                        message:
                            'На ${AcademicCalendar.displayYear(_year)} н. р. '
                            'каталог вибіркових дисциплін для вашої групи ще '
                            'не опубліковано.',
                      ),
                    ]
                  : [
                      for (final v in views) ...[
                        _Block(
                          view: v,
                          busy: _busySeason == v.season.id,
                          onPick: (o) => _pick(v, o),
                        ),
                        const SizedBox(height: AppSpace.s6),
                      ],
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.view, required this.busy, required this.onPick});

  final ElectiveBlockView view;
  final bool busy;
  final ValueChanged<ElectiveOffering> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = view.season;
    final sel = view.selection;
    final interactive = !busy && (view.canPick || view.canChange);

    final String hint;
    if (sel != null && sel.assigned) {
      hint = 'Дисципліну призначено наказом. Змінити її може лише адміністрація.';
    } else if (sel != null && sel.status == SelectionStatus.confirmed) {
      hint = 'Вибір підтверджено — змінити його вже не можна.';
    } else if (view.canChange) {
      hint = 'Щоб змінити вибір, оберіть інший варіант.';
    } else if (view.canPick) {
      hint = s.status == CatalogStatus.late
          ? 'Продовжений вибір: обраний варіант потім змінити не вийде.'
          : 'Оберіть один варіант.';
    } else if (sel != null) {
      hint = 'Вікно вибору закрите — змінити вибір не можна.';
    } else {
      hint = 'Вікно вибору закрите. Якщо ви не обрали дисципліну, її '
          'призначить адміністрація.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        SectionHeader(
          title: s.blockName,
          description: '${s.semesterNumber} семестр · ${s.status.label}',
        ),
        if (sel != null)
          AppAlert(
            tone: AppAlertTone.success,
            message: 'Ваш вибір: «${sel.componentName}» · ${sel.status.label}',
          ),
        Text(hint, style: AppText.caption.copyWith(color: c.mutedForeground)),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s1,
          ),
          child: busy
              ? const LoadingView(padding: EdgeInsets.all(AppSpace.s4))
              : Column(
                  children: [
                    for (var i = 0; i < s.offerings.length; i++)
                      _OfferingRow(
                        offering: s.offerings[i],
                        selected: sel?.componentId == s.offerings[i].component.id,
                        divider: i < s.offerings.length - 1,
                        onTap: interactive && !s.offerings[i].isHigherEd
                            ? () => onPick(s.offerings[i])
                            : null,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _OfferingRow extends StatelessWidget {
  const _OfferingRow({
    required this.offering,
    required this.selected,
    required this.divider,
    this.onTap,
  });

  final ElectiveOffering offering;
  final bool selected;
  final bool divider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final o = offering;
    final meta = o.component.meta;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: onTap != null,
      label: o.component.name,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
          decoration: BoxDecoration(
            border: divider ? Border(bottom: BorderSide(color: c.border)) : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  selected ? LucideIcons.circleCheck : LucideIcons.circle,
                  size: 20,
                  color: selected ? c.primary : c.mutedForeground,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s1,
                  children: [
                    Text(
                      o.component.name,
                      style: AppText.bodyMedium.copyWith(
                        color: selected ? c.primary : c.foreground,
                      ),
                    ),
                    if (meta.isNotEmpty)
                      Text(
                        meta,
                        style: AppText.caption.copyWith(color: c.mutedForeground),
                      ),
                    if (o.description != null)
                      Text(
                        o.description!,
                        style: AppText.body.copyWith(color: c.foreground),
                      ),
                    if (o.isHigherEd)
                      Text(
                        'Дисципліна вищої освіти — лише з дозволу директора; '
                        'зверніться до адміністрації.',
                        style: AppText.caption.copyWith(color: c.warning),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

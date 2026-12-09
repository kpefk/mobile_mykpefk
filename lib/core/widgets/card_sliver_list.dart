import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Довгий список у картці (`AppCard`) для `CustomScrollView`: будує рядки
/// ліниво, як список користувачів адміністратора.
class CardSliverList extends StatelessWidget {
  const CardSliverList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.bottom = AppSpace.s6,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index, bool divider)
  itemBuilder;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(AppSpace.screen, 0, AppSpace.screen, bottom),
      sliver: DecoratedSliver(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: c.border),
        ),
        sliver: SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s1,
          ),
          sliver: SliverList.builder(
            itemCount: itemCount,
            itemBuilder: (context, i) =>
                itemBuilder(context, i, i < itemCount - 1),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_theme.dart';

/// Герб КПЕФК — компонент `Brand/Crest`. У темній темі — білий варіант.
class BrandCrest extends StatelessWidget {
  const BrandCrest({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SvgPicture.asset(
      dark
          ? 'assets/brand/kpefk-emblem-white.svg'
          : 'assets/brand/kpefk-emblem.svg',
      width: size,
      height: size,
      semanticsLabel: 'Герб КПЕФК',
    );
  }
}

/// Герб + «MyKPEFK» + «ВСП КПЕФК ЛНТУ» — компонент `Brand/Lockup`.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s3,
      children: [
        const BrandCrest(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('MyKPEFK', style: AppText.h2.copyWith(color: c.foreground)),
            Text(
              'ВСП КПЕФК ЛНТУ',
              style: AppText.overline.copyWith(color: c.mutedForeground),
            ),
          ],
        ),
      ],
    );
  }
}

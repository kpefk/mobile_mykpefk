import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Верхня панель — компонент `AppBar` (висота 60, кнопка «назад» 44×44).
class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({
    super.key,
    this.title,
    this.subtitle,
    this.onBack,
    this.action,
    this.handleSystemBack = true,
  });

  final String? title;
  final String? subtitle;

  /// Типово — `context.pop()`, а якщо повертатися нікуди — на вхід.
  final VoidCallback? onBack;

  /// Кнопка праворуч (напр. `AppBarAction`).
  final Widget? action;

  /// Системна кнопка «назад» на екрані, під яким нічого немає (відкрито з
  /// push чи через `go`), виконує те саме, що й кнопка на панелі, — замість
  /// закриття застосунку. Вимикають екрани з власним `PopScope` (журнал).
  final bool handleSystemBack;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  void _back(BuildContext context) {
    final back = onBack;
    if (back != null) {
      back();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bar = _buildBar(context);
    if (!handleSystemBack) return bar;
    // Під екраном є інший маршрут — звичайне закриття, перехоплювати нічого.
    final hasRouteBelow = ModalRoute.of(context)?.canPop ?? true;
    return PopScope(
      canPop: hasRouteBelow,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back(context);
      },
      child: bar,
    );
  }

  Widget _buildBar(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 60,
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpace.s4, right: AppSpace.s3),
          child: Row(
            spacing: AppSpace.s2,
            children: [
              Semantics(
                button: true,
                label: 'Назад',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _back(context),
                  child: SizedBox.square(
                    dimension: AppSpace.tapTarget,
                    child: Align(
                      alignment: const Alignment(-0.5, 0),
                      child: Icon(
                        LucideIcons.arrowLeft,
                        size: 24,
                        color: c.foreground,
                      ),
                    ),
                  ),
                ),
              ),
              if (title != null)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: AppText.caption.copyWith(
                            color: c.mutedForeground,
                          ),
                        ),
                      Text(
                        title!,
                        style: AppText.h2.copyWith(color: c.foreground),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}

/// Каркас екрана-форми (авторизація тощо): прокрутка, поля 16 px,
/// проміжок [gap] між блоками й [footer], притиснутий донизу, коли вміст
/// коротший за екран (як `Spacer` у макетах Figma).
class FormScreen extends StatelessWidget {
  const FormScreen({
    super.key,
    required this.content,
    this.footer = const [],
    this.showBack = true,
    this.onBack,
    this.topPadding = AppSpace.s4,
    this.gap = AppSpace.s4,
  });

  final List<Widget> content;
  final List<Widget> footer;
  final bool showBack;
  final VoidCallback? onBack;
  final double topPadding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showBack ? TopBar(onBack: onBack) : null,
      body: SafeArea(
        top: !showBack,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              AppSpace.screen,
              topPadding,
              AppSpace.screen,
              AppSpace.s6,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - topPadding - AppSpace.s6,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    ...content,
                    if (footer.isNotEmpty) ...[const Spacer(), ...footer],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Заголовок екрана: `Heading/H1` + опис `Body/Default` (відступ 6).
class ScreenHeading extends StatelessWidget {
  const ScreenHeading({super.key, required this.title, this.description});

  final String title;
  final Widget? description;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: AppText.h1.copyWith(color: c.foreground)),
        ),
        if (description != null)
          DefaultTextStyle.merge(
            style: AppText.body.copyWith(color: c.mutedForeground),
            child: description!,
          ),
      ],
    );
  }
}

/// Іконка в кольоровій плитці над заголовком (56 px — звичайна, 80 px — на
/// екранах результату «Лист надіслано», «Пароль змінено»).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.large = false,
    this.success = false,
  });

  final IconData icon;
  final bool large;

  /// Зелена плитка (`success` 12 %) замість синьої (`primary-light`).
  final bool success;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = large ? 80.0 : 56.0;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: success ? c.success.withValues(alpha: 0.12) : c.primaryLight,
          borderRadius: BorderRadius.circular(large ? AppRadius.x3l : 16),
        ),
        child: Icon(
          icon,
          size: large ? 40 : 28,
          color: success ? c.success : c.primary,
        ),
      ),
    );
  }
}

/// Розділювач із текстом — компонент `Divider/Text` («або продовжити з»).
class TextDivider extends StatelessWidget {
  const TextDivider(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = Expanded(child: Container(height: 1, color: c.border));
    return Row(
      spacing: AppSpace.s3,
      children: [
        line,
        Text(text, style: AppText.caption.copyWith(color: c.mutedForeground)),
        line,
      ],
    );
  }
}

/// Рядок «Текст? Посилання» по центру (напр. «Вже маєте акаунт? Увійти»).
class InlineLink extends StatelessWidget {
  const InlineLink({
    super.key,
    required this.prefix,
    required this.link,
    required this.onTap,
  });

  final String prefix;
  final String link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '$prefix ',
          style: AppText.body.copyWith(color: c.mutedForeground),
        ),
        Semantics(
          link: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Text(
              link,
              style: AppText.body.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

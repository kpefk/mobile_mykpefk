import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../api/api_exception.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

/// Текст помилки для людини: [ApiException] уже українською.
String errorMessageOf(Object error) => error is ApiException
    ? error.message
    : 'Щось пішло не так. Спробуйте ще раз.';

/// Індикатор завантаження розділу або екрана.
class LoadingView extends StatelessWidget {
  const LoadingView({
    super.key,
    this.padding = const EdgeInsets.all(AppSpace.s8),
  });

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: const Center(
        child: SizedBox.square(
          dimension: 28,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}

/// Порожній стан або помилка: іконка в плитці, заголовок, пояснення і
/// необов'язкова кнопка (для помилки — «Спробувати ще раз»).
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.destructive = false,
  });

  /// Помилка з кнопкою повтору.
  factory MessageView.error(Object error, {Key? key, VoidCallback? onRetry}) =>
      MessageView(
        key: key,
        icon: LucideIcons.cloudAlert,
        title: 'Не вдалося завантажити',
        message: errorMessageOf(error),
        actionLabel: onRetry == null ? null : 'Спробувати ще раз',
        onAction: onRetry,
        destructive: true,
      );

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = destructive ? c.destructive : c.mutedForeground;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s3,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Icon(icon, size: 24, color: tone),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.h3.copyWith(color: c.foreground),
          ),
          if (message != null)
            Text(
              message!,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: c.mutedForeground),
            ),
          if (actionLabel != null && onAction != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s1),
              child: AppButton(
                label: actionLabel!,
                variant: AppButtonVariant.outline,
                expand: false,
                onPressed: onAction,
              ),
            ),
        ],
      ),
    );
  }
}

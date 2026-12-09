import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';
import 'app_text_field.dart';
import 'state_views.dart';

/// Варіант для [showSearchPicker].
class PickerOption<T> {
  const PickerOption({required this.value, required this.title, this.subtitle});

  final T value;
  final String title;
  final String? subtitle;
}

/// Шторка вибору зі списку з пошуком (групи, викладачі). Повертає вибране
/// значення або `null`.
Future<T?> showSearchPicker<T>(
  BuildContext context, {
  required String title,
  required String searchHint,
  required List<PickerOption<T>> options,
  T? selected,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: context.colors.card,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.x2l)),
  ),
  builder: (context) => FractionallySizedBox(
    heightFactor: 0.85,
    child: _SearchPicker<T>(
      title: title,
      searchHint: searchHint,
      options: options,
      selected: selected,
    ),
  ),
);

class _SearchPicker<T> extends StatefulWidget {
  const _SearchPicker({
    required this.title,
    required this.searchHint,
    required this.options,
    this.selected,
  });

  final String title;
  final String searchHint;
  final List<PickerOption<T>> options;
  final T? selected;

  @override
  State<_SearchPicker<T>> createState() => _SearchPickerState<T>();
}

class _SearchPickerState<T> extends State<_SearchPicker<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final q = _query.trim().toLowerCase();
    final items = [
      for (final o in widget.options)
        if (q.isEmpty ||
            o.title.toLowerCase().contains(q) ||
            (o.subtitle?.toLowerCase().contains(q) ?? false))
          o,
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              0,
              AppSpace.screen,
              AppSpace.s3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s3,
              children: [
                Text(
                  widget.title,
                  style: AppText.h2.copyWith(color: c.foreground),
                ),
                AppTextField(
                  label: widget.searchHint,
                  hint: 'Пошук',
                  leadingIcon: LucideIcons.search,
                  onChanged: (v) => setState(() => _query = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const MessageView(
                    icon: LucideIcons.searchX,
                    title: 'Нічого не знайдено',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: AppSpace.s6),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      indent: AppSpace.screen,
                      endIndent: AppSpace.screen,
                      color: c.border,
                    ),
                    itemBuilder: (context, i) {
                      final o = items[i];
                      final active = o.value == widget.selected;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.screen,
                        ),
                        title: Text(
                          o.title,
                          style: AppText.bodyMedium.copyWith(
                            color: active ? c.primary : c.foreground,
                          ),
                        ),
                        subtitle: o.subtitle == null
                            ? null
                            : Text(
                                o.subtitle!,
                                style: AppText.caption.copyWith(
                                  color: c.mutedForeground,
                                ),
                              ),
                        trailing: active
                            ? Icon(
                                LucideIcons.check,
                                size: 20,
                                color: c.primary,
                              )
                            : null,
                        onTap: () => Navigator.pop(context, o.value),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

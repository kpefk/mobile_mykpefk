import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_screen.dart';
import '../application/classrooms_providers.dart';

/// Фото кабінету за `fileId`: байти з [classroomPhotoProvider] (кеш),
/// під час завантаження — індикатор, при помилці — іконка «немає фото».
/// [cacheWidth] — ширина декодування в логічних пікселях (мініатюри).
class ClassroomPhoto extends ConsumerWidget {
  const ClassroomPhoto({
    super.key,
    required this.fileId,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.semanticLabel,
    this.compact = false,
  });

  final String fileId;
  final BoxFit fit;
  final double? cacheWidth;
  final String? semanticLabel;

  /// Мініатюра: менші індикатор та іконка.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final photo = ref.watch(classroomPhotoProvider(fileId));
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ColoredBox(
      color: c.surfaceSubtle,
      child: photo.when(
        loading: () => Center(
          child: SizedBox.square(
            dimension: compact ? 16 : 28,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: c.mutedForeground,
            ),
          ),
        ),
        error: (_, _) => _broken(c),
        data: (bytes) => Image.memory(
          bytes,
          fit: fit,
          gaplessPlayback: true,
          cacheWidth: cacheWidth == null ? null : (cacheWidth! * dpr).round(),
          semanticLabel: semanticLabel,
          errorBuilder: (_, _, _) => _broken(c),
        ),
      ),
    );
  }

  Widget _broken(AppColors c) => Center(
    child: Semantics(
      label: 'Фото недоступне',
      child: Icon(
        LucideIcons.imageOff,
        size: compact ? 18 : 32,
        color: c.mutedForeground,
      ),
    ),
  );
}

/// Мініатюра для рядка списку (40×40, як плитка `EntityRow`).
class ClassroomThumbnail extends StatelessWidget {
  const ClassroomThumbnail({super.key, required this.fileId, this.size = 40});

  final String fileId;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: SizedBox.square(
      dimension: size,
      child: ClassroomPhoto(fileId: fileId, cacheWidth: size, compact: true),
    ),
  );
}

/// Галерея картки кабінету: гортання (PageView) з індикатором сторінок,
/// натискання — повноекранний перегляд.
class ClassroomGallery extends StatefulWidget {
  const ClassroomGallery({super.key, required this.ids, this.title});

  final List<String> ids;

  /// Заголовок повноекранного перегляду (напр. `Ауд. 305`).
  final String? title;

  @override
  State<ClassroomGallery> createState() => _ClassroomGalleryState();
}

class _ClassroomGalleryState extends State<ClassroomGallery> {
  late final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openViewer(int index) async {
    final last = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ClassroomPhotoViewer(
          ids: widget.ids,
          initialIndex: index,
          title: widget.title,
        ),
      ),
    );
    if (last != null && mounted && _controller.hasClients) {
      _controller.jumpToPage(last);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ids = widget.ids;
    return Column(
      spacing: AppSpace.s2,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: PageView.builder(
              controller: _controller,
              itemCount: ids.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => Semantics(
                button: true,
                label: 'Фото кабінету ${i + 1} з ${ids.length}, відкрити',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openViewer(i),
                  child: ClassroomPhoto(fileId: ids[i]),
                ),
              ),
            ),
          ),
        ),
        if (ids.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              for (var i = 0; i < ids.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: i == _page ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    color: i == _page ? c.primary : c.border,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Повноекранний перегляд фото: гортання, масштабування двома пальцями.
/// Повертає індекс останнього переглянутого фото.
class ClassroomPhotoViewer extends StatefulWidget {
  const ClassroomPhotoViewer({
    super.key,
    required this.ids,
    this.initialIndex = 0,
    this.title,
  });

  final List<String> ids;
  final int initialIndex;
  final String? title;

  @override
  State<ClassroomPhotoViewer> createState() => _ClassroomPhotoViewerState();
}

class _ClassroomPhotoViewerState extends State<ClassroomPhotoViewer> {
  late int _index = widget.initialIndex;
  late final _controller = PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: TopBar(
        title: widget.title ?? 'Фото кабінету',
        subtitle: 'Фото ${_index + 1} з ${widget.ids.length}',
        onBack: () => Navigator.of(context).pop(_index),
      ),
      body: SafeArea(
        top: false,
        child: PageView.builder(
          controller: _controller,
          itemCount: widget.ids.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) => InteractiveViewer(
            maxScale: 4,
            child: ClassroomPhoto(
              fileId: widget.ids[i],
              fit: BoxFit.contain,
              semanticLabel: 'Фото кабінету ${i + 1}',
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

import 'requestAttachment.dart';

/// Preview of the files picked for a request: a row of image thumbnails (the
/// last one shows "+N" and opens all of them in a sheet) followed by a list
/// row for each video or document. Removing a file is reported through
/// [onRemove].
class RequestAttachmentPreview extends StatelessWidget {
  const RequestAttachmentPreview({
    required this.files,
    required this.onRemove,
    super.key,
  });

  final List<RequestAttachment> files;
  final ValueChanged<RequestAttachment> onRemove;

  static const int _maxVisibleImageThumbnails = 4;

  @override
  Widget build(final BuildContext context) {
    final List<RequestAttachment> images = files
        .where((f) => f.type == 'image')
        .toList();
    final List<RequestAttachment> others = files
        .where((f) => f.type != 'image')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (images.isNotEmpty) _buildImageRow(context, images),
        if (images.isNotEmpty && others.isNotEmpty)
          const CustomSizedBox(height: 12),
        for (int i = 0; i < others.length; i++) ...[
          if (i > 0) const CustomSizedBox(height: 8),
          _buildFileListRow(context, others[i]),
        ],
      ],
    );
  }

  Widget _buildImageRow(
    final BuildContext context,
    final List<RequestAttachment> images,
  ) {
    final int visibleCount = images.length > _maxVisibleImageThumbnails
        ? _maxVisibleImageThumbnails
        : images.length;
    final int remaining = images.length - _maxVisibleImageThumbnails;

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        shrinkWrap: true,
        itemCount: visibleCount,
        separatorBuilder: (_, __) => const CustomSizedBox(width: 12),
        itemBuilder: (context, index) {
          if (index == visibleCount - 1 && remaining > 0) {
            return _buildImageOverflowTile(
              context,
              images[index],
              remaining,
              images,
            );
          }
          return _buildImageThumbnail(context, images[index]);
        },
      ),
    );
  }

  Widget _buildImageThumbnail(
    final BuildContext context,
    final RequestAttachment file,
  ) => SizedBox(
    height: 48,
    width: 48,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            File(file.path),
            height: 48,
            width: 48,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: -4,
          right: -4,
          child: CustomInkWellContainer(
            onTap: () => onRemove(file),
            child: CustomContainer(
              height: 16,
              width: 16,
              borderRadius: 8,
              color: context.colors.surfacePrimary,
              border: Border.all(color: context.colors.borderDefault),
              child: Icon(
                Icons.close_rounded,
                size: 11,
                color: context.colors.iconPrimary,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildImageOverflowTile(
    final BuildContext context,
    final RequestAttachment file,
    final int remaining,
    final List<RequestAttachment> allImages,
  ) => CustomInkWellContainer(
    onTap: () => _showAllImagesBottomSheet(context, allImages),
    child: SizedBox(
      height: 48,
      width: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            Image.file(
              File(file.path),
              height: 48,
              width: 48,
              fit: BoxFit.cover,
            ),
            Container(
              height: 48,
              width: 48,
              color: context.colors.overlayDefault,
              alignment: Alignment.center,
              child: CustomText(
                '+$remaining',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: context.colors.textInverseLight,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _showAllImagesBottomSheet(
    final BuildContext context,
    final List<RequestAttachment> images,
  ) {
    UiUtils.showBottomSheet(
      context: context,
      useSafeArea: true,
      child: StatefulBuilder(
        builder: (final sheetContext, final setSheetState) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 8,
                  decoration: BoxDecoration(
                    color: sheetContext.colors.backgroundTertiary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
              const CustomSizedBox(height: 16),
              CustomText(
                'images'.translate(context: sheetContext),
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: sheetContext.colors.textPrimary,
              ),
              const CustomSizedBox(height: 8),
              Divider(height: 1, color: sheetContext.colors.borderMuted),
              const CustomSizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final file in List<RequestAttachment>.from(images))
                        _buildBottomSheetImageTile(
                          sheetContext,
                          file,
                          images,
                          setSheetState,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSheetImageTile(
    final BuildContext context,
    final RequestAttachment file,
    final List<RequestAttachment> images,
    final StateSetter setSheetState,
  ) => SizedBox(
    height: 80,
    width: 80,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.file(
            File(file.path),
            height: 80,
            width: 80,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: -4,
          right: -4,
          child: CustomInkWellContainer(
            onTap: () {
              onRemove(file);
              setSheetState(() => images.remove(file));
              if (images.isEmpty && context.mounted) Navigator.pop(context);
            },
            child: CustomContainer(
              height: 20,
              width: 20,
              borderRadius: 10,
              color: context.colors.surfacePrimary,
              border: Border.all(color: context.colors.borderDefault),
              child: Icon(
                Icons.close_rounded,
                size: 14,
                color: context.colors.iconPrimary,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildFileListRow(
    final BuildContext context,
    final RequestAttachment file,
  ) => CustomContainer(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    color: context.colors.backgroundSecondary,
    borderRadius: 8,
    child: Row(
      children: [
        CustomSvgPicture(
          svgImage: file.type == 'video' ? AppAssets.play : AppAssets.fileText,
          height: 20,
          width: 20,
          color: context.colors.iconSecondary,
          avoideResponsive: true,
        ),
        const CustomSizedBox(width: 8),
        Expanded(
          child: CustomText(
            file.name,
            maxLines: 1,
            fontSize: 13,
            color: context.colors.textPrimary,
          ),
        ),
        CustomInkWellContainer(
          onTap: () => onRemove(file),
          child: Icon(
            Icons.close_rounded,
            size: 18,
            color: context.colors.iconSecondary,
          ),
        ),
      ],
    ),
  );
}

import 'package:e_demand/app/generalImports.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'requestAttachment.dart';
import 'requestAttachmentPreview.dart';
import 'requestFormCard.dart';

/// "Attach reference files" card of the request service form: type switcher,
/// upload box, file pickers with the admin's count / size limits, and a
/// preview of what was picked. The picked files live in [controller].
///
/// Shows nothing when the custom job settings are missing or disable every
/// upload type.
class RequestAttachmentsCard extends StatefulWidget {
  const RequestAttachmentsCard({required this.controller, super.key});

  final RequestAttachmentsController controller;

  @override
  State<RequestAttachmentsCard> createState() => _RequestAttachmentsCardState();
}

class _RequestAttachmentsCardState extends State<RequestAttachmentsCard> {
  String? _attachmentType;

  List<RequestAttachment> get _selectedFiles => widget.controller.files;

  String _attachmentTypeLabel(final String type) => switch (type) {
    'video' => 'videos'.translate(context: context),
    'document' => 'documents'.translate(context: context),
    _ => 'images'.translate(context: context),
  };

  @override
  Widget build(final BuildContext context) {
    final CustomJobSettings? settings = context
        .read<SystemSettingCubit>()
        .customJobSettings;
    if (settings == null) return const SizedBox.shrink();

    final List<String> allowedTypes = [
      if (settings.allowImageUploads) 'image',
      if (settings.allowVideoUploads) 'video',
      if (settings.allowDocumentUploads) 'document',
    ];
    if (allowedTypes.isEmpty) return const SizedBox.shrink();
    if (_attachmentType == null || !allowedTypes.contains(_attachmentType)) {
      _attachmentType = allowedTypes.first;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: RequestFormCard(
        title: 'attachReferenceFiles'.translate(context: context),
        trailingHeader: allowedTypes.length > 1
            ? _buildTypeDropdown(allowedTypes)
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildUploadBox(settings),
            if (_selectedFiles.isNotEmpty) ...[
              const CustomSizedBox(height: 12),
              RequestAttachmentPreview(
                files: _selectedFiles,
                onRemove: (final file) =>
                    setState(() => _selectedFiles.remove(file)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTypeDropdown(final List<String> allowedTypes) =>
      PopupMenuButton<String>(
        onSelected: (value) => setState(() => _attachmentType = value),
        color: context.colors.surfacePrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        itemBuilder: (context) => [
          for (final type in allowedTypes)
            PopupMenuItem<String>(
              value: type,
              child: CustomText(
                _attachmentTypeLabel(type),
                fontSize: 14,
                color: context.colors.textPrimary,
              ),
            ),
        ],
        child: CustomContainer(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          color: context.colors.backgroundSecondary,
          border: Border.all(color: context.colors.borderDefault),
          borderRadius: 8,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomText(
                _attachmentTypeLabel(_attachmentType!),
                fontSize: 12,
                color: context.colors.textPrimary,
              ),
              const CustomSizedBox(width: 4),
              CustomSvgPicture(
                svgImage: AppAssets.downArrow,
                height: 16,
                width: 16,
                color: context.colors.iconPrimary,
                avoideResponsive: true,
              ),
            ],
          ),
        ),
      );

  Widget _buildUploadBox(final CustomJobSettings settings) {
    final String sizeMb = _attachmentType == 'video'
        ? settings.maxFileSizeVideo.toString()
        : _attachmentType == 'document'
        ? settings.maxFileSizeOther.toString()
        : settings.maxFileSizeImages.toString();
    final String extLabel = _attachmentType == 'video'
        ? 'MP4, MOV'
        : _attachmentType == 'document'
        ? 'PDF, DOC'
        : 'JPG, PNG';
    final String uploadLabelKey = _attachmentType == 'video'
        ? 'uploadVideos'
        : _attachmentType == 'document'
        ? 'uploadDocuments'
        : 'uploadImages';

    return CustomInkWellContainer(
      onTap: () {
        if (_selectedFiles.length >= settings.maxFilesAllowed) {
          UiUtils.showMessage(
            context,
            '${'maxFilesReached'.translate(context: context)} (${settings.maxFilesAllowed})',
            ToastificationType.warning,
          );
          return;
        }
        if (_attachmentType == 'video') {
          _pickVideos(settings);
        } else if (_attachmentType == 'document') {
          _pickDocuments(settings);
        } else {
          _pickImages(settings);
        }
      },
      child: CustomContainer(
        width: double.infinity,
        color: context.colors.backgroundSecondary,
        borderRadius: 8,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: DashedRect(
                color: context.colors.borderDefault,
                strokeWidth: 1.5,
                gap: 4,
                borderRadius: 8,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomContainer(
                    height: 40,
                    width: 40,
                    borderRadius: 24,
                    color: context.colors.backgroundSecondary,
                    child: Center(
                      child: CustomSvgPicture(
                        svgImage: AppAssets.fileText,
                        height: 24,
                        width: 24,
                        color: context.colors.iconPrimary,
                        avoideResponsive: true,
                      ),
                    ),
                  ),
                  const CustomSizedBox(height: 8),
                  CustomText(
                    uploadLabelKey.translate(context: context),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textPrimary,
                  ),
                  const CustomSizedBox(height: 2),
                  CustomText(
                    '${'upTo'.translate(context: context)} $sizeMb${'mb'.translate(context: context)} • $extLabel',
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: context.colors.textSecondary,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImages(CustomJobSettings settings) async {
    if (_selectedFiles.length >= settings.maxFilesAllowed) {
      UiUtils.showMessage(
        context,
        '${'maxFilesReached'.translate(context: context)} (${settings.maxFilesAllowed})',
        ToastificationType.warning,
      );
      return;
    }
    try {
      final picker = ImagePicker();
      final result = await picker.pickMultiImage();
      int oversized = 0;
      for (final file in result) {
        if (_selectedFiles.length >= settings.maxFilesAllowed) break;
        final size = await File(file.path).length();
        if (size > settings.maxFileSizeImages * 1024 * 1024) {
          oversized++;
          continue;
        }
        if (!_selectedFiles.any((f) => f.path == file.path)) {
          _selectedFiles.add(
            RequestAttachment(path: file.path, name: file.name, type: 'image'),
          );
        }
      }
      if (oversized > 0 && mounted) {
        UiUtils.showMessage(
          context,
          '${'fileSizeExceededLimit'.translate(context: context)} (${settings.maxFileSizeImages} ${'mb'.translate(context: context)})',
          ToastificationType.warning,
        );
      }
    } on PlatformException catch (_) {
      if (mounted) {
        UiUtils.showMessage(
          context,
          'permissionNotGiven'.translate(context: context),
          ToastificationType.error,
        );
      }
    }
    setState(() {});
  }

  Future<void> _pickVideos(CustomJobSettings settings) async {
    if (_selectedFiles.length >= settings.maxFilesAllowed) {
      UiUtils.showMessage(
        context,
        '${'maxFilesReached'.translate(context: context)} (${settings.maxFilesAllowed})',
        ToastificationType.warning,
      );
      return;
    }
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'mp4',
          'mov',
          'avi',
          'mkv',
          'wmv',
          '3gp',
          'webm',
          'm4v',
        ],
      );
      if (result.isNotEmpty) {
        int oversized = 0;
        for (final file in result) {
          if (_selectedFiles.length >= settings.maxFilesAllowed) break;
          final path = file.path;
          if (path == null) continue;
          if ((await file.length() ?? 0) >
              settings.maxFileSizeVideo * 1024 * 1024) {
            oversized++;
            continue;
          }
          if (!_selectedFiles.any((f) => f.path == path)) {
            _selectedFiles.add(
              RequestAttachment(path: path, name: file.name, type: 'video'),
            );
          }
        }
        if (oversized > 0 && mounted) {
          UiUtils.showMessage(
            context,
            '${'fileSizeExceededLimit'.translate(context: context)} (${settings.maxFileSizeVideo} ${'mb'.translate(context: context)})',
            ToastificationType.warning,
          );
        }
      }
    } on PlatformException catch (_) {
      if (mounted) {
        UiUtils.showMessage(
          context,
          'permissionNotGiven'.translate(context: context),
          ToastificationType.error,
        );
      }
    }
    setState(() {});
  }

  Future<void> _pickDocuments(CustomJobSettings settings) async {
    if (_selectedFiles.length >= settings.maxFilesAllowed) {
      UiUtils.showMessage(
        context,
        '${'maxFilesReached'.translate(context: context)} (${settings.maxFilesAllowed})',
        ToastificationType.warning,
      );
      return;
    }
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'ppt',
          'pptx',
          'txt',
          'csv',
        ],
      );
      if (result.isNotEmpty) {
        int oversized = 0;
        for (final file in result) {
          if (_selectedFiles.length >= settings.maxFilesAllowed) break;
          final path = file.path;
          if (path == null) continue;
          if ((await file.length() ?? 0) >
              settings.maxFileSizeOther * 1024 * 1024) {
            oversized++;
            continue;
          }
          if (!_selectedFiles.any((f) => f.path == path)) {
            _selectedFiles.add(
              RequestAttachment(path: path, name: file.name, type: 'document'),
            );
          }
        }
        if (oversized > 0 && mounted) {
          UiUtils.showMessage(
            context,
            '${'fileSizeExceededLimit'.translate(context: context)} (${settings.maxFileSizeOther} ${'mb'.translate(context: context)})',
            ToastificationType.warning,
          );
        }
      }
    } on PlatformException catch (_) {
      if (mounted) {
        UiUtils.showMessage(
          context,
          'permissionNotGiven'.translate(context: context),
          ToastificationType.error,
        );
      }
    }
    setState(() {});
  }
}

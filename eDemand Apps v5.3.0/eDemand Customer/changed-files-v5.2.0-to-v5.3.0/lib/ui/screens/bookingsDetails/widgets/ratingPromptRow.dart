import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

class RatingPromptRow extends StatelessWidget {
  const RatingPromptRow({
    super.key,
    required this.title,
    required this.subtitleKey,
    required this.onRate,
    this.buttonLabelKey,
  });

  final String title;
  final String subtitleKey;
  final VoidCallback onRate;
  final String? buttonLabelKey;

  @override
  Widget build(final BuildContext context) => Row(
    children: [
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomContainer(
              padding: const EdgeInsets.all(8),
              color: context.colors.backgroundWarningSubtle,
              borderRadius: 24,
              child: CustomSvgPicture(
                svgImage: AppAssets.icStar,
                height: 20,
                width: 20,
                color: context.colors.iconWarning,
                avoideResponsive: true,
              ),
            ),
            const CustomSizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomText(
                    title,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textPrimary,
                  ),
                  const CustomSizedBox(height: 4),
                  CustomText(
                    subtitleKey.translate(context: context),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: context.colors.textSecondary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const CustomSizedBox(width: 12),
      CustomInkWellContainer(
        borderRadius: BorderRadius.circular(8),
        onTap: onRate,
        child: CustomContainer(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: context.colors.backgroundBrand,
          borderRadius: 8,
          child: CustomText(
            buttonLabelKey!.translate(context: context),
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: context.colors.textInverseLight,
          ),
        ),
      ),
    ],
  );
}

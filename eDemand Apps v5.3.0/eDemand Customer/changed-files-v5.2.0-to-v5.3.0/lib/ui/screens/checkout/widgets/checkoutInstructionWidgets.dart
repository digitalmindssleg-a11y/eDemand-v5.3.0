import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

/// "Write instruction" prompt shown while the provider instruction is empty.
/// [fullWidth] stretches it across the screen (custom job layout).
class WriteInstructionField extends StatelessWidget {
  const WriteInstructionField({this.fullWidth = false, super.key});

  final bool fullWidth;

  @override
  Widget build(final BuildContext context) => CustomContainer(
    width: fullWidth ? double.infinity : null,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    color: fullWidth
        ? context.colors.backgroundPrimary
        : context.colors.backgroundSecondary,
    border: fullWidth ? null : Border.all(color: context.colors.borderDefault),
    borderRadius: 12,
    child: Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      children: [
        CustomSvgPicture(
          svgImage: AppAssets.edit,
          color: context.colors.iconPrimary,
          height: 16,
          width: 16,
          avoideResponsive: true,
        ),
        const CustomSizedBox(width: 8),
        CustomText(
          'writeInstruction'.translate(context: context),
          color: context.colors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          fontStyle: FontStyle.normal,
        ),
      ],
    ),
  );
}

/// The instruction the customer wrote, with an edit button.
class FilledInstructionField extends StatelessWidget {
  const FilledInstructionField({
    required this.text,
    required this.onEdit,
    super.key,
  });

  final String text;
  final VoidCallback onEdit;

  @override
  Widget build(final BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomText(
                'providerInstruction'.translate(context: context),
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: context.colors.textSecondary,
              ),
              const CustomSizedBox(height: 4),
              CustomText(
                text,
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: context.colors.textPrimary,
              ),
            ],
          ),
        ),
        const CustomSizedBox(width: 8),
        CustomInkWellContainer(
          borderRadius: BorderRadius.circular(24),
          onTap: onEdit,
          child: CustomContainer(
            padding: const EdgeInsets.all(8),
            color: context.colors.backgroundSecondary,
            borderRadius: 24,
            child: CustomSvgPicture(
              svgImage: AppAssets.edit,
              color: context.colors.iconPrimary,
              height: 20,
              width: 20,
              avoideResponsive: true,
            ),
          ),
        ),
      ],
    ),
  );
}

/// "Add more items" pill: goes back to the provider to keep shopping.
class AddMoreItemPill extends StatelessWidget {
  const AddMoreItemPill({
    required this.providerId,
    required this.cartFromProvider,
    super.key,
  });

  final String? providerId;
  final bool? cartFromProvider;

  @override
  Widget build(final BuildContext context) => CustomInkWellContainer(
    borderRadius: BorderRadius.circular(12),
    onTap: () {
      if (cartFromProvider == true) {
        Navigator.pop(context);
      } else {
        Navigator.pop(context);
        Navigator.pushNamed(
          context,
          providerRoute,
          arguments: {"providerId": providerId},
        );
      }
    },
    child: CustomContainer(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: context.colors.backgroundSecondary,
      border: Border.all(color: context.colors.borderDefault),
      borderRadius: 12,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomSvgPicture(
            svgImage: AppAssets.plus,
            height: 16,
            width: 16,
            color: context.colors.iconPrimary,
            avoideResponsive: true,
          ),
          const CustomSizedBox(width: 8),
          CustomText(
            'addMoreItem'.translate(context: context),
            color: context.colors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ],
      ),
    ),
  );
}

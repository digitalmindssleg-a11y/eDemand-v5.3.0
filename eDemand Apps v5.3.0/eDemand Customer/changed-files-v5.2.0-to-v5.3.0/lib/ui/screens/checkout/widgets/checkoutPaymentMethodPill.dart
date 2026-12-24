import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

/// "Pay using" pill in the checkout footer. Shows the selected payment method
/// and opens a sheet to switch it.
class CheckoutPaymentMethodPill extends StatelessWidget {
  const CheckoutPaymentMethodPill({
    required this.enabledPaymentMethods,
    required this.selectedPaymentMethod,
    required this.onMethodSelected,
    super.key,
  });

  final List<Map<String, dynamic>> enabledPaymentMethods;
  final String? selectedPaymentMethod;
  final ValueChanged<String> onMethodSelected;

  void _openMethodsSheet(final BuildContext context) {
    UiUtils.removeFocus();
    UiUtils.showBottomSheet(
      context: context,
      enableDrag: true,
      child: Padding(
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
                  color: context.colors.backgroundTertiary,
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
            const CustomSizedBox(height: 16),
            CustomText(
              'selectPayment'.translate(context: context),
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: context.colors.textPrimary,
            ),
            const CustomSizedBox(height: 16),
            Divider(height: 1, color: context.colors.borderDefault),
            const CustomSizedBox(height: 16),
            _buildMethodsList(context),
            CustomSizedBox(height: MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodsList(final BuildContext context) => ListView.separated(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    itemCount: enabledPaymentMethods.length,
    separatorBuilder: (final context, final index) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: CustomSizedBox(
        height: 1,
        width: double.infinity,
        child: DashedRect(
          color: context.colors.borderDefault,
          strokeWidth: 1,
          gap: 4,
        ),
      ),
    ),
    itemBuilder: (context, index) {
      final Map<String, dynamic> paymentMethod = enabledPaymentMethods[index];
      return CustomRadioOptionsWidget(
        image: paymentMethod["image"] ?? '',
        title: paymentMethod["title"] ?? '',
        value: paymentMethod["paymentType"] ?? '',
        groupValue: selectedPaymentMethod ?? '',
        applyAccentColor: false,
        onChanged: (final Object? selectedValue) {
          onMethodSelected(selectedValue.toString());
          Navigator.pop(context);
        },
      );
    },
  );

  @override
  Widget build(final BuildContext context) {
    final Map<String, dynamic> current = enabledPaymentMethods.firstWhere(
      (final m) => m["paymentType"] == selectedPaymentMethod,
      orElse: () =>
          enabledPaymentMethods.isNotEmpty ? enabledPaymentMethods.first : {},
    );
    return CustomInkWellContainer(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openMethodsSheet(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomText(
            'payUsing'.translate(context: context),
            fontSize: 11,
            color: context.colors.textSecondary,
          ),
          const CustomSizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if ((current["image"] ?? '').toString().isNotEmpty) ...[
                CustomContainer(
                  borderRadius: 4,
                  child: CustomSvgPicture(
                    svgImage: current["image"].toString(),
                    height: 18,
                    width: 18,
                  ),
                ),
                const CustomSizedBox(width: 4),
              ],
              CustomText(
                (current["title"] ?? '').toString().translate(context: context),
                fontSize: 14,
                fontWeight: FontWeight.w500,
                maxLines: 1,
                color: context.colors.textPrimary,
              ),
              CustomSvgPicture(
                svgImage: AppAssets.downArrow,
                height: 20,
                width: 20,
                color: context.colors.iconSecondary,
                avoideResponsive: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

/// "Offers & coupons" card on the checkout screen: shows the applied promo
/// (with remove), or the first suggested promo with a one tap apply, and links
/// to the full promo code list.
///
/// The applied promo itself lives in the screen; this widget reports changes
/// through [onPromoApplied] / [onPromoRemoved].
class CheckoutPromoSection extends StatelessWidget {
  const CheckoutPromoSection({
    required this.isFrom,
    required this.providerId,
    required this.isAtStore,
    required this.appliedPromocode,
    required this.onPromoApplied,
    required this.onPromoRemoved,
    super.key,
  });

  final String isFrom;
  final String providerId;
  final bool isAtStore;
  final Promocode? appliedPromocode;
  final void Function(Promocode? promocode, double discount) onPromoApplied;
  final VoidCallback onPromoRemoved;

  String _discountLabel(final BuildContext context, final Promocode promo) {
    final String currency = context.read<SystemSettingCubit>().systemCurrency;
    return '${promo.discount ?? ''}'
        '${promo.discountType == "percentage" ? '%' : ' $currency'} '
        '${'off'.translate(context: context)}';
  }

  String _minOrderLabel(final BuildContext context, final Promocode promo) =>
      "${'onMinimumServiceOf'.translate(context: context)} "
      "${(promo.minimumOrderAmount ?? '0').priceFormat(context)}";

  void _openAllPromos(final BuildContext context) {
    if (providerId == "0") {
      UiUtils.showMessage(
        context,
        'somethingWentWrong'.translate(context: context),
        ToastificationType.warning,
      );
      return;
    }
    Navigator.pushNamed(
      context,
      promocodeScreen,
      arguments: {
        "isFrom": isFrom,
        "providerID": providerId,
        "isAtStoreOptionSelected": isAtStore ? "1" : "0",
      },
    ).then((final Object? value) {
      if (value != null) {
        final parameter = value as Map;
        onPromoApplied(
          parameter["appliedPromocode"],
          double.parse(parameter["discount"]),
        );
      }
    });
  }

  Widget _buildOfferRow(
    final BuildContext context, {
    required final String discountLabel,
    required final String subtitleLabel,
    required final String buttonLabel,
    required final Color buttonColor,
    required final VoidCallback? onButtonTap,
    final bool isLoading = false,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const CustomSvgPicture(
        svgImage: AppAssets.verified,
        height: 24,
        width: 24,
        avoideResponsive: true,
      ),
      const CustomSizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomText(
              discountLabel,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: context.colors.textPrimary,
            ),
            CustomText(
              subtitleLabel,
              fontSize: 12,
              color: context.colors.textTertiary,
            ),
          ],
        ),
      ),
      const CustomSizedBox(width: 8),
      CustomInkWellContainer(
        borderRadius: BorderRadius.circular(UiUtils.borderRadiusOf12),
        onTap: onButtonTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: isLoading
              ? CustomSizedBox(
                  height: 16,
                  width: 16,
                  child: CustomCircularProgressIndicator(color: buttonColor),
                )
              : CustomText(buttonLabel, fontSize: 14, color: buttonColor),
        ),
      ),
    ],
  );

  Widget _buildSuggestedPromoRow() =>
      BlocBuilder<GetAllPromocodesCubit, GetAllPromocodesState>(
        builder:
            (
              final BuildContext context,
              final GetAllPromocodesState promoState,
            ) {
              final Promocode? suggested =
                  promoState is GetAllPromocodesFetchSuccess &&
                      promoState.promocodeList.isNotEmpty
                  ? promoState.promocodeList.first
                  : null;

              if (suggested == null) {
                return CustomText(
                  "applyCouponAndGetExtraDiscount".translate(context: context),
                  fontSize: 12,
                  color: context.colors.textSecondary,
                );
              }

              return BlocConsumer<
                ValidatePromocodeCubit,
                ValidatePromoCodeState
              >(
                listener:
                    (
                      final BuildContext context,
                      final ValidatePromoCodeState validateState,
                    ) {
                      if (validateState is ValidatePromoCodeSuccess &&
                          validateState.promoCodeId == suggested.id) {
                        if (!validateState.error) {
                          onPromoApplied(
                            suggested,
                            double.tryParse(validateState.discountAmount) ?? 0,
                          );
                        } else {
                          UiUtils.showMessage(
                            context,
                            validateState.message,
                            ToastificationType.error,
                          );
                        }
                      } else if (validateState is ValidatePromoCodeFailure) {
                        UiUtils.showMessage(
                          context,
                          validateState.errorMessage,
                          ToastificationType.error,
                        );
                      }
                    },
                builder:
                    (
                      final BuildContext context,
                      final ValidatePromoCodeState validateState,
                    ) {
                      final bool isApplying =
                          validateState is ValidatePromoCodeInProgress &&
                          validateState.promoCodeID == suggested.id;
                      return _buildOfferRow(
                        context,
                        discountLabel: _discountLabel(context, suggested),
                        subtitleLabel: _minOrderLabel(context, suggested),
                        buttonLabel: 'apply'.translate(context: context),
                        buttonColor: context.colors.textBrand,
                        isLoading: isApplying,
                        onButtonTap: isApplying
                            ? null
                            : () {
                                context
                                    .read<ValidatePromocodeCubit>()
                                    .validatePromoCodes(
                                      totalAmount: context
                                          .read<CartCubit>()
                                          .getCartSubTotalAmount(
                                            isFrom: isFrom,
                                            isAtStoreBooked: isAtStore,
                                          ),
                                      promoCodeID: suggested.id!,
                                      providerId: providerId,
                                    );
                              },
                      );
                    },
              );
            },
      );

  Widget _buildPromoErrorText() => BlocBuilder<CartCubit, CartState>(
    builder: (final BuildContext context, final CartState state) {
      final String error = state is CartFetchSuccess
          ? ((isFrom == 'cart' ? state.cartData : state.reOrderCartData)
                    ?.promoError ??
                '')
          : '';
      if (error.isEmpty) return const CustomSizedBox();
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: CustomText(error, fontSize: 12, color: context.colors.textError),
      );
    },
  );

  @override
  Widget build(final BuildContext context) {
    final Promocode? applied = appliedPromocode;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: CustomContainer(
        padding: const EdgeInsets.all(12),
        color: context.colors.surfacePrimary,
        borderRadius: 12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: CustomText(
                    'offerAndCoupons'.translate(context: context),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textPrimary,
                  ),
                ),
                CustomInkWellContainer(
                  onTap: () => _openAllPromos(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomText(
                        'viewAll'.translate(context: context),
                        fontSize: 14,
                        color: context.colors.textBrand,
                      ),
                      const CustomSizedBox(width: 4),
                      CustomSvgPicture(
                        svgImage:
                            Directionality.of(context) == TextDirection.rtl
                            ? AppAssets.backArrow
                            : AppAssets.backArrowLtr,
                        height: 20,
                        width: 20,
                        color: context.colors.iconBrand,
                        avoideResponsive: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const CustomSizedBox(height: 12),
            Divider(height: 1, color: context.colors.borderDefault),
            const CustomSizedBox(height: 12),
            if (applied != null) ...[
              _buildOfferRow(
                context,
                discountLabel: _discountLabel(context, applied),
                subtitleLabel: _minOrderLabel(context, applied),
                buttonLabel: 'remove'.translate(context: context),
                buttonColor: context.colors.textError,
                onButtonTap: onPromoRemoved,
              ),
              _buildPromoErrorText(),
            ] else
              _buildSuggestedPromoRow(),
          ],
        ),
      ),
    );
  }
}

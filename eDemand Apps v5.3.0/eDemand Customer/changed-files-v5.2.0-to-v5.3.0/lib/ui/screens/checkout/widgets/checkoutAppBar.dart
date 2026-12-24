import 'package:e_demand/app/generalImports.dart';
import 'package:e_demand/ui/widgets/bottomsheets/layouts/cartListBottomSheet.dart';
import 'package:flutter/material.dart';


class CheckoutAppBarTitle extends StatelessWidget {
  const CheckoutAppBarTitle({
    required this.isFrom,
    required this.providerName,
    required this.companyName,
    required this.getCurrentTotalAmount,
    super.key,
  });

  final String isFrom;
  final String providerName;
  final String companyName;
  final String Function() getCurrentTotalAmount;

  int _currentServiceCount(final CartState cartState) {
    if (isFrom == "customJobRequest") return 1;
    if (cartState is CartFetchSuccess) {
      final List<CartDetails>? details = isFrom == "cart"
          ? cartState.cartData.cartDetails
          : cartState.reOrderCartData?.cartDetails;
      if (details == null) return 0;
      final Set<String> distinctServiceIds = details
          .map((final d) => d.serviceId)
          .whereType<String>()
          .where((final id) => id.isNotEmpty)
          .toSet();
      return distinctServiceIds.isNotEmpty
          ? distinctServiceIds.length
          : details.length;
    }
    return 0;
  }

  Widget _buildSubtitle(
    final BuildContext context, {
    required final int serviceCount,
    required final String amount,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CustomText(
        '$serviceCount ${(serviceCount > 1 ? "services" : "service").translate(context: context)}',
        fontSize: 12,
        color: context.colors.textSecondary,
      ),
      const CustomSizedBox(width: 6),
      CustomContainer(
        height: 4,
        width: 4,
        shape: BoxShape.circle,
        color: context.colors.textTertiary,
      ),
      const CustomSizedBox(width: 6),
      CustomText(amount, fontSize: 12, color: context.colors.textSecondary),
    ],
  );

  @override
  Widget build(final BuildContext context) {
    Widget titleColumn(final int serviceCount, final String amount) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomText(
          companyName.isNotEmpty ? companyName : providerName,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          maxLines: 1,
          color: context.colors.textPrimary,
        ),
        const CustomSizedBox(height: 2),
        _buildSubtitle(context, serviceCount: serviceCount, amount: amount),
      ],
    );

    if (isFrom == "customJobRequest") {
      return BlocBuilder<MyRequestCartCubit, MyRequestCartState>(
        builder: (context, state) => titleColumn(
          1,
          state is MyRequestCartSuccess
              ? state.pricing != null
                    ? getCurrentTotalAmount().countryPriceFormat(context)
                    : getCurrentTotalAmount().priceFormat(context)
              : '',
        ),
      );
    }
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, state) => titleColumn(
        _currentServiceCount(state),
        state is CartFetchSuccess
            ? getCurrentTotalAmount().countryPriceFormat(context)
            : '',
      ),
    );
  }
}

/// App bar action that switches between provider carts. Hidden unless the
/// customer has items from more than one provider.
class CheckoutProviderSwitchAction extends StatelessWidget {
  const CheckoutProviderSwitchAction({
    required this.isFrom,
    required this.providerId,
    super.key,
  });

  final String isFrom;
  final String providerId;

  bool _hasMultipleProviderCarts(final CartState cartState) =>
      cartState is CartFetchSuccess &&
      (cartState.cartData.otherCarts?.any(
            (final c) => c.cartDetails?.isNotEmpty ?? false,
          ) ??
          false);

  void _onTap(final BuildContext context) {
    final CartState cartState = context.read<CartCubit>().state;
    final bool hasMultipleProviderCarts = _hasMultipleProviderCarts(cartState);

    if (isFrom == "cart" && hasMultipleProviderCarts) {
      Navigator.pop(context);
      final BuildContext rootContext = UiUtils.rootNavigatorKey.currentContext!;
      UiUtils.showBottomSheet(
        context: rootContext,
        enableDrag: true,
        child: const CartListBottomSheet(),
      ).then((final value) {
        if (!rootContext.mounted) return;
        if (value is Map) {
          Navigator.of(rootContext).pushNamed(
            scheduleScreenRoute,
            arguments: {
              "isFrom": "cart",
              "providerName": value["providerName"] ?? '',
              "providerId": value["providerId"] ?? "0",
              "companyName": value["companyName"] ?? '',
              "providerAdvanceBookingDays": value["providerAdvanceBookingDays"],
              "cartId": value["cartId"] ?? '',
            },
          );
        }
      });
      return;
    }

    Navigator.pushNamed(
      context,
      providerRoute,
      arguments: {"providerId": providerId},
    );
  }

  @override
  Widget build(final BuildContext context) {
    final bool hasMultipleProviderCarts = _hasMultipleProviderCarts(
      context.watch<CartCubit>().state,
    );
    if (!hasMultipleProviderCarts) return const CustomSizedBox();

    final bool canOpenProvider = providerId.isNotEmpty && providerId != "0";
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 16),
      child: CustomInkWellContainer(
        borderRadius: BorderRadius.circular(20),
        onTap: canOpenProvider ? () => _onTap(context) : null,
        child: CustomContainer(
          padding: const EdgeInsets.all(8),
          color: context.colors.surfacePrimary,
          borderRadius: 24,
          child: CustomSvgPicture(
            svgImage: AppAssets.userSwitch,
            height: 24,
            width: 24,
            color: context.colors.iconPrimary,
            avoideResponsive: true,
          ),
        ),
      ),
    );
  }
}

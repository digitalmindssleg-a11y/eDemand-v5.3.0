import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

/// Bill details of the checkout screen. Builds the rows for a regular /
/// re-booked cart, or for a custom job request, and hands them to
/// [CheckoutBillDetailsCard].
class CheckoutBillSection extends StatelessWidget {
  const CheckoutBillSection({
    required this.isFrom,
    required this.isAtStore,
    required this.promoCodeDiscount,
    required this.isExpanded,
    required this.onToggle,
    super.key,
  });

  final String isFrom;
  final bool isAtStore;

  /// Discount from validate_promo_code, used until the cart itself is priced
  /// with the promo (re-booking carts are never re-priced).
  final double promoCodeDiscount;
  final bool isExpanded;
  final VoidCallback onToggle;

  Widget _row(final String title, final String value) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: ChargesTile(
      title: title,
      value: value,
      fontSize: 14,
      fontweight: FontWeight.w400,
    ),
  );

  Widget _totalRow(
    final BuildContext context, {
    required final String title,
    required final String value,
  }) => ChargesTile(
    title: title,
    value: value,
    fontSize: 16,
    fontweight: FontWeight.w700,
    titleColor: context.colors.textPrimary,
    valueColor: context.colors.textBrand,
  );

  @override
  Widget build(final BuildContext context) => isFrom == "customJobRequest"
      ? BlocBuilder<MyRequestCartCubit, MyRequestCartState>(
          builder: (final context, final state) {
            if (state is MyRequestCartInProgress) {
              return Center(
                child: CircularProgressIndicator(
                  color: context.colors.iconBrand,
                ),
              );
            }
            if (state is MyRequestCartSuccess) {
              final Cart? pricing = state.pricing;
              return pricing != null
                  ? _buildCustomJobPricedBill(context, pricing)
                  : _buildCustomJobEstimateBill(context, state.bidderData);
            }
            return const CustomSizedBox();
          },
        )
      : BlocBuilder<CartCubit, CartState>(
          builder: (final context, final state) => state is CartFetchSuccess
              ? _buildCartBill(context, state)
              : const CustomSizedBox(),
        );

  /// Custom job bill from the bid's stored estimate, used when get_cart has
  /// not priced the request.
  Widget _buildCustomJobEstimateBill(
    final BuildContext context,
    final BidProvider bidder,
  ) {
    final bool showTax = context.read<SystemSettingCubit>().showTaxOnCheckout;
    final double finalTotal =
        (double.tryParse(bidder.finalTotal ?? bidder.counterPrice) ?? 0) +
        (!isAtStore
            ? (double.tryParse(bidder.visitingCharges ?? "0") ?? 0)
            : 0);
    final String finalTotalText = finalTotal
        .toStringAsFixed(2)
        .priceFormat(context);

    return CheckoutBillDetailsCard(
      isExpanded: isExpanded,
      onToggle: onToggle,
      rows: [
        ChargesTile(
          title: 'subTotal'.translate(context: context),
          value:
              (showTax
                      ? bidder.counterPrice
                      : bidder.finalTotal ?? bidder.counterPrice)
                  .priceFormat(context),
          fontSize: 14,
          fontweight: FontWeight.w400,
        ),
        if (showTax &&
            (double.tryParse(bidder.taxAmount ?? "0") ?? 0.0) > 0) ...[
          const CustomSizedBox(height: 8),
          ChargesTile(
            title: 'tax'.translate(context: context),
            value: "+ ${(bidder.taxAmount ?? "0").priceFormat(context)}",
            fontSize: 14,
          ),
        ],
        if (bidder.visitingCharges != null &&
            bidder.visitingCharges != '0' &&
            bidder.visitingCharges != '' &&
            bidder.visitingCharges != 'null' &&
            !isAtStore) ...[
          const CustomSizedBox(height: 8),
          ChargesTile(
            title: 'visitingCharge'.translate(context: context),
            value: '+ ${bidder.visitingCharges!.priceFormat(context)}',
            fontSize: 14,
            fontweight: FontWeight.w400,
          ),
        ],
        if (!isAtStore) ...[
          const CustomSizedBox(height: 8),
          Divider(height: 1, color: context.colors.borderDefault),
          const CustomSizedBox(height: 8),
          _totalRow(
            context,
            title: 'totalAmount'.translate(context: context),
            value: finalTotalText,
          ),
        ],
      ],
      showSavedBanner: false,
      savedAmountText: '',
      finalTotalText: finalTotalText,
    );
  }

  /// Custom job bill from get_cart pricing: the tax, fee and visiting charge
  /// lines place_order will charge, same shape as the cart bill without a promo.
  Widget _buildCustomJobPricedBill(
    final BuildContext context,
    final Cart cart,
  ) {
    final bool showTax = context.read<SystemSettingCubit>().showTaxOnCheckout;
    final bool useBreakdown =
        showTax && (cart.taxBreakdown?.groups.isNotEmpty ?? false);
    final double tax = double.tryParse(cart.taxValue ?? '') ?? 0;
    final double visiting = double.tryParse(cart.visitingCharges ?? '') ?? 0;
    final String totalText = cart
        .payableAmount(atStore: isAtStore)
        .toStringAsFixed(2)
        .countryPriceFormat(context);

    String money(final String? value) =>
        (value == null || value.isEmpty ? '0' : value).countryPriceFormat(
          context,
        );

    return CheckoutBillDetailsCard(
      isExpanded: isExpanded,
      onToggle: onToggle,
      rows: [
        if (useBreakdown)
          TaxBreakdownRows(cart: cart, atStore: isAtStore)
        else ...[
          ChargesTile(
            title: 'subTotal'.translate(context: context),
            value: money(showTax ? cart.subTotalWithoutTax : cart.subTotal),
            fontSize: 14,
          ),
          if (showTax && tax > 0)
            _row(
              'tax'.translate(context: context),
              '+ ${money(cart.taxValue)}',
            ),
          for (final Fees fee in cart.fees ?? const <Fees>[])
            _row(fee.title ?? '', '+ ${money(fee.amount)}'),
          if (!isAtStore && visiting > 0)
            _row(
              'visitingCharge'.translate(context: context),
              '+ ${money(cart.visitingCharges)}',
            ),
        ],
        const CustomSizedBox(height: 8),
        Divider(height: 1, color: context.colors.borderDefault),
        const CustomSizedBox(height: 8),
        _totalRow(
          context,
          title: 'totalAmount'.translate(context: context),
          value: totalText,
        ),
      ],
      showSavedBanner: false,
      savedAmountText: '',
      finalTotalText: totalText,
    );
  }

  Widget _buildCartBill(
    final BuildContext context,
    final CartFetchSuccess state,
  ) {
    if (state.cartData.cartDetails == null &&
        state.reOrderCartData?.cartDetails == null) {
      return const CustomSizedBox();
    }
    final bool showTax = context.read<SystemSettingCubit>().showTaxOnCheckout;
    final bool isCart = isFrom == "cart";
    final Cart? shownCart = isCart ? state.cartData : state.reOrderCartData;

    final String subTotal = showTax
        ? shownCart?.subTotalWithoutTax ?? "0"
        : shownCart?.subTotal ?? "0";

    final double preDiscountTotal =
        shownCart?.payableAmount(atStore: isAtStore, withPromo: false) ?? 0;

    // The backend prices the promo into the cart (`promo`, `final_total`);
    // with `promo_error` it is priced without it. Reorder carts are not
    // re-priced, so those keep the amount from validate_promo_code.
    final bool promoApplied =
        shownCart != null &&
        shownCart.hasBackendPromo &&
        (shownCart.promoError ?? '').isEmpty;
    final double localDiscount =
        promoApplied || (shownCart?.promoError ?? '').isNotEmpty
        ? 0
        : promoCodeDiscount;
    // `promo.discount` comes off the services' price before tax, so the promo
    // also removes `promo_tax_reduction` of tax. Shown as two lines; every
    // "saved" label uses their sum.
    final double promoDiscount = promoApplied
        ? shownCart.promoDiscount ?? 0
        : localDiscount;
    final double promoTaxReduction = promoApplied
        ? shownCart.promoTaxReduction
        : 0;
    final double savedAmount = promoDiscount + promoTaxReduction;
    final double finalTotal = promoApplied
        ? shownCart.payableAmount(atStore: isAtStore)
        : preDiscountTotal - localDiscount;
    final String finalTotalText = finalTotal
        .toStringAsFixed(2)
        .countryPriceFormat(context);
    final String? originalTotalText = savedAmount > 0
        ? preDiscountTotal.toStringAsFixed(2).countryPriceFormat(context)
        : null;
    final String savedAmountValue = savedAmount
        .toStringAsFixed(2)
        .countryPriceFormat(context);
    final String? savedBadgeText = savedAmount > 0
        ? '${'saved'.translate(context: context)} $savedAmountValue'
        : null;

    final bool useBreakdown =
        showTax &&
        shownCart?.taxBreakdown != null &&
        shownCart!.taxBreakdown!.groups.isNotEmpty;

    final String visitingText = shownCart?.visitingCharges ?? '';
    final double legacyTax = double.tryParse(shownCart?.taxValue ?? '0') ?? 0;

    final List<Widget> rows = [
      if (useBreakdown)
        TaxBreakdownRows(cart: shownCart, atStore: isAtStore)
      else ...[
        ChargesTile(
          title: 'itemTotal'.translate(context: context),
          value: subTotal.countryPriceFormat(context),
          fontSize: 14,
        ),
        if (showTax && legacyTax > 0)
          _row(
            'tax'.translate(context: context),
            '+ ${legacyTax.toStringAsFixed(2).countryPriceFormat(context)}',
          ),
        for (final Fees fee in shownCart?.fees ?? const <Fees>[])
          _row(
            fee.title ?? '',
            '+ ${(fee.amount ?? "0").countryPriceFormat(context)}',
          ),
      ],
      // One quiet row; its arrow explains why the saving is more than the
      // promo's own discount.
      if (promoTaxReduction > 0)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: ExpandableChargeRow(
            key: const ValueKey('promo'),
            title: "couponDiscount".translate(context: context),
            amount: '- $savedAmountValue',
            details: [
              for (final (String, double) line in [
                ('discount', promoDiscount),
                ('promoTaxReduction', promoTaxReduction),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ChargesTile(
                    title: line.$1.translate(context: context),
                    value:
                        '- ${line.$2.toStringAsFixed(2).countryPriceFormat(context)}',
                    fontSize: 12,
                    fontweight: FontWeight.w400,
                    titleColor: context.colors.textTertiary,
                    valueColor: context.colors.textSecondary,
                  ),
                ),
            ],
          ),
        )
      else if (promoDiscount > 0)
        _row(
          "couponDiscount".translate(context: context),
          '- ${promoDiscount.toStringAsFixed(2).countryPriceFormat(context)}',
        ),
      if (!useBreakdown &&
          !isAtStore &&
          visitingText.isNotEmpty &&
          visitingText != '0' &&
          visitingText != 'null')
        _row(
          'visitingCharge'.translate(context: context),
          '+ ${visitingText.countryPriceFormat(context)}',
        ),
      const CustomSizedBox(height: 8),
      Divider(height: 1, color: context.colors.borderDefault),
      const CustomSizedBox(height: 8),
      _totalRow(
        context,
        title: 'totalAmount'.translate(context: context),
        value: finalTotalText,
      ),
    ];

    return CheckoutBillDetailsCard(
      isExpanded: isExpanded,
      onToggle: onToggle,
      rows: rows,
      showSavedBanner: savedAmount > 0,
      savedAmountText:
          '${'youSaved'.translate(context: context)} $savedAmountValue ${'onThisBooking'.translate(context: context)}',
      finalTotalText: finalTotalText,
      originalTotalText: originalTotalText,
      savedBadgeText: savedBadgeText,
    );
  }
}

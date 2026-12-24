import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

class CheckoutBillDetailsCard extends StatelessWidget {
  const CheckoutBillDetailsCard({
    required this.rows,
    required this.showSavedBanner,
    required this.savedAmountText,
    required this.finalTotalText,
    required this.isExpanded,
    required this.onToggle,
    this.originalTotalText,
    this.savedBadgeText,
    super.key,
  });

  final List<Widget> rows;
  final bool showSavedBanner;
  final String savedAmountText;
  final String finalTotalText;
  final String? originalTotalText;
  final String? savedBadgeText;
  final bool isExpanded;
  final VoidCallback onToggle;

  Widget _buildBillToggleButton(final BuildContext context) =>
      CustomInkWellContainer(
        borderRadius: BorderRadius.circular(24),
        onTap: onToggle,
        child: CustomContainer(
          padding: const EdgeInsets.all(8),
          color: context.colors.backgroundSecondary,
          shape: BoxShape.circle,
          child: CustomSvgPicture(
            svgImage: isExpanded ? AppAssets.upArrow : AppAssets.downArrow,
            height: 20,
            width: 20,
            color: context.colors.iconPrimary,
            avoideResponsive: true,
          ),
        ),
      );

  Widget _buildCollapsedBillSummary(
    final BuildContext context, {
    required final String finalTotalText,
    final String? originalTotalText,
    final String? savedBadgeText,
  }) {
    final bool hasDiscount = originalTotalText != null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CustomContainer(
          padding: const EdgeInsets.all(8),
          color: context.colors.backgroundSecondary,
          borderRadius: 12,
          child: CustomSvgPicture(
            svgImage: AppAssets.fileText,
            height: 16,
            width: 16,
            color: context.colors.iconPrimary,
            avoideResponsive: true,
          ),
        ),
        const CustomSizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomText(
                    '${'totalBill'.translate(context: context)} ',
                    fontSize: 14,
                    color: context.colors.textPrimary,
                  ),
                  if (hasDiscount) ...[
                    CustomText(
                      '$originalTotalText, ',
                      fontSize: 14,
                      color: context.colors.textPrimary,
                      showLineThrough: true,
                    ),
                  ],
                  CustomText(
                    finalTotalText,
                    fontSize: 14,
                    fontWeight: hasDiscount ? FontWeight.w600 : FontWeight.w400,
                    color: context.colors.textPrimary,
                  ),
                ],
              ),
              if (savedBadgeText != null) ...[
                const CustomSizedBox(height: 4),
                CustomContainer(
                  padding: const EdgeInsets.all(4),
                  color: context.colors.backgroundBrandSubtle,
                  borderRadius: 4,
                  child: CustomText(
                    savedBadgeText,
                    fontSize: 11,
                    color: context.colors.textBrand,
                  ),
                ),
              ],
            ],
          ),
        ),
        const CustomSizedBox(width: 8),
        _buildBillToggleButton(context),
      ],
    );
  }

  @override
  Widget build(final BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: CustomContainer(
      padding: const EdgeInsets.all(12),
      color: context.colors.surfacePrimary,
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isExpanded) ...[
            Row(
              children: [
                Expanded(
                  child: CustomText(
                    'billDetails'.translate(context: context),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textPrimary,
                  ),
                ),
                _buildBillToggleButton(context),
              ],
            ),
            const CustomSizedBox(height: 12),
            Divider(height: 1, color: context.colors.borderDefault),
            const CustomSizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: rows,
            ),
            if (showSavedBanner) ...[
              const CustomSizedBox(height: 12),
              CustomContainer(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                color: context.colors.backgroundSuccessSubtle,
                borderRadius: 8,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomSvgPicture(
                      svgImage: AppAssets.verified,
                      height: 24,
                      width: 24,
                      avoideResponsive: true,
                      color: context.colors.backgroundSuccess,
                    ),
                    const CustomSizedBox(width: 8),
                    Flexible(
                      child: CustomText(
                        savedAmountText,
                        fontSize: 12,
                        color: context.colors.textSuccess,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ] else
            _buildCollapsedBillSummary(
              context,
              finalTotalText: finalTotalText,
              originalTotalText: originalTotalText,
              savedBadgeText: savedBadgeText,
            ),
        ],
      ),
    ),
  );
}

class ChargesTile extends StatelessWidget {
  final String title;
  final String value;
  final double fontSize;
  final FontWeight? fontweight;
  final Color? titleColor;
  final Color? valueColor;

  const ChargesTile({
    super.key,
    required this.title,
    required this.value,
    required this.fontSize,
    this.fontweight,
    this.titleColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: CustomText(
            title,
            fontSize: fontSize,
            fontWeight: fontweight,
            maxLines: 1,
            color: titleColor ?? context.colors.textSecondary,
          ),
        ),
        CustomText(
          value,
          textAlign: TextAlign.end,
          maxLines: 2,
          fontWeight: fontweight,
          fontSize: fontSize,
          color: valueColor ?? context.colors.textPrimary,
        ),
      ],
    );
  }
}

class TaxBreakdownRows extends StatelessWidget {
  const TaxBreakdownRows({
    required this.cart,
    required this.atStore,
    super.key,
  });

  final Cart cart;
  final bool atStore;

  @override
  Widget build(final BuildContext context) {
    final TaxBreakdown breakdown = cart.taxBreakdown!;

    String money(final double amount) =>
        amount.toStringAsFixed(2).countryPriceFormat(context);
    String percent(final double p) =>
        p == p.roundToDouble() ? p.toInt().toString() : p.toString();

    Widget plainRow(final String title, final String amount) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ChargesTile(
        title: title,
        value: amount,
        fontSize: 14,
        fontweight: FontWeight.w400,
        titleColor: context.colors.textPrimary,
      ),
    );

    // A charge row; when it has taxes its arrow opens base price + each tax.
    Widget chargeRow({
      required final String key,
      required final String title,
      required final String amount,
      required final double baseAmount,
      required final List<TaxComponent> components,
    }) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ExpandableChargeRow(
        key: ValueKey(key),
        title: title,
        amount: amount,
        details: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ChargesTile(
              title: 'basePrice'.translate(context: context),
              value: money(baseAmount),
              fontSize: 12,
              fontweight: FontWeight.w400,
              titleColor: context.colors.textTertiary,
              valueColor: context.colors.textSecondary,
            ),
          ),
          for (final TaxComponent c in components)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ChargesTile(
                title:
                    '${c.name.isEmpty ? 'tax'.translate(context: context) : c.name}'
                    '${c.percentage > 0 ? ' (${percent(c.percentage)}%)' : ''}',
                value: '+ ${money(c.amount)}',
                fontSize: 12,
                fontweight: FontWeight.w400,
                titleColor: context.colors.textTertiary,
                valueColor: context.colors.textSecondary,
              ),
            ),
        ],
      ),
    );

    String titleOf(final String key, final TaxGroup g) {
      if (g.title.isNotEmpty) return g.title;
      if (key == 'visiting_charges') {
        return 'visitingCharge'.translate(context: context);
      }
      if (key == 'services') return 'services'.translate(context: context);
      return cart.fees
              ?.where((final f) => 'fee_${f.id}' == key)
              .firstOrNull
              ?.title ??
          '';
    }

    Widget rowFor(final String key, final TaxGroup g) {
      final String amount =
          '${key == 'services' ? '' : '+ '}${money(g.totalWithTax)}';
      final List<TaxComponent> taxes = g.components
          .where((final c) => c.amount > 0)
          .toList();
      final String title = titleOf(key, g);
      return taxes.isEmpty
          ? plainRow(title, amount)
          : chargeRow(
              key: key,
              title: title,
              amount: amount,
              baseAmount: g.baseAmount,
              components: taxes,
            );
    }

    final List<Widget> rows = [];
    final Set<String> shown = {};
    void addGroup(final String key) {
      final TaxGroup? g = breakdown.groups[key];
      if (g == null || !shown.add(key)) return;
      rows.add(rowFor(key, g));
    }

    addGroup('services');
    if (!atStore) {
      if (breakdown.groups.containsKey('visiting_charges')) {
        addGroup('visiting_charges');
      } else if ((double.tryParse(cart.visitingCharges ?? '') ?? 0) > 0) {
        rows.add(
          plainRow(
            'visitingCharge'.translate(context: context),
            '+ ${(cart.visitingCharges ?? '0').countryPriceFormat(context)}',
          ),
        );
      }
    }
    for (final Fees fee in cart.fees ?? const <Fees>[]) {
      if (breakdown.groups.containsKey('fee_${fee.id}')) {
        addGroup('fee_${fee.id}');
      } else {
        rows.add(
          plainRow(
            fee.title ?? '',
            '+ ${(fee.amount ?? '0').countryPriceFormat(context)}',
          ),
        );
      }
    }
    for (final String key in breakdown.groups.keys) {
      if (atStore && key == 'visiting_charges') continue;
      addGroup(key);
    }
    return Column(children: rows);
  }
}

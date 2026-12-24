import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

class CheckoutServiceLocationSection extends StatelessWidget {
  const CheckoutServiceLocationSection({
    required this.showAddress,
    required this.showDeliverableOptions,
    required this.deliverableOptions,
    required this.selectedDeliverableOption,
    required this.deliverablePillKey,
    required this.isAtStore,
    required this.isBillingSeparate,
    required this.billingSameAsService,
    required this.billingAddress,
    required this.onAddressesFetched,
    required this.resolveSelectedAddress,
    required this.onAddressSelected,
    required this.onAddressAdded,
    required this.onDeliverableOptionSelected,
    required this.onBillingSameAsServiceChanged,
    required this.onPickBillingAddress,
    this.providerAddress,
    this.providerLatitude,
    this.providerLongitude,
    super.key,
  });

  final bool showAddress;
  final bool showDeliverableOptions;
  final List<Map<String, String>> deliverableOptions;
  final String selectedDeliverableOption;
  final GlobalKey deliverablePillKey;
  final bool isAtStore;
  final bool isBillingSeparate;
  final bool billingSameAsService;

  /// Billing address that will be sent with the order.
  final GetAddressModel? billingAddress;
  final String? providerAddress;
  final double? providerLatitude;
  final double? providerLongitude;

  /// Called when the saved addresses finished loading.
  final void Function(BuildContext context, List<GetAddressModel> addresses)
  onAddressesFetched;

  /// Picks the address to show (default first) for a non-empty address list.
  final GetAddressModel Function(List<GetAddressModel> addresses)
  resolveSelectedAddress;
  final ValueChanged<GetAddressModel> onAddressSelected;
  final VoidCallback onAddressAdded;
  final ValueChanged<String> onDeliverableOptionSelected;
  final ValueChanged<bool> onBillingSameAsServiceChanged;
  final VoidCallback onPickBillingAddress;

  Widget _buildServiceLocationValue(
    final BuildContext context, {
    required final String value,
    required final VoidCallback onTap,
    final String? labelKey,
  }) => CustomInkWellContainer(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomText(
          (labelKey ?? 'serviceLocation').translate(context: context),
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: context.colors.textSecondary,
        ),
        const CustomSizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: CustomText(
                value,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                maxLines: 1,
                color: context.colors.textPrimary,
              ),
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
      ],
    ),
  );

  Widget _buildBillingLocation(
    final BuildContext context, {
    final bool withTopGap = true,
  }) {
    final GetAddressModel? billing = billingAddress;
    return Padding(
      padding: EdgeInsets.only(top: withTopGap ? 12 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isAtStore)
            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: CustomCheckBox(
                    value: billingSameAsService,
                    onChanged: (final bool? v) =>
                        onBillingSameAsServiceChanged(v ?? true),
                  ),
                ),
                const CustomSizedBox(width: 8),
                Expanded(
                  child: CustomText(
                    'billingSameAsServiceAddress'.translate(context: context),
                    fontSize: 12,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          if (isBillingSeparate) ...[
            if (!isAtStore) const CustomSizedBox(height: 8),
            _buildServiceLocationValue(
              context,
              labelKey: 'billingAddress',
              value: billing == null
                  ? 'selectBillingAddress'.translate(context: context)
                  : [
                      billing.regionAndCountry,
                      billing.mobile,
                    ].where((final p) => (p ?? '').isNotEmpty).join(' · '),
              onTap: onPickBillingAddress,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddressSelector(final BuildContext context) {
    return BlocListener<AddAddressCubit, AddAddressState>(
      listener:
          (final BuildContext context, final AddAddressState addAddressState) {
            if (addAddressState is AddAddressFail) {
              UiUtils.showMessage(
                context,
                addAddressState.error.toString(),
                ToastificationType.error,
              );
            }
          },
      child: BlocConsumer<GetAddressCubit, GetAddressState>(
        listener:
            (
              final BuildContext context,
              final GetAddressState getAddressState,
            ) {
              if (getAddressState is GetAddressSuccess) {
                onAddressesFetched(context, getAddressState.data);
              }
            },
        builder:
            (
              final BuildContext context,
              final GetAddressState getAddressState,
            ) {
              if (getAddressState is GetAddressSuccess) {
                if (getAddressState.data.isEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomText(
                        'noServiceAddressAdded'.translate(context: context),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.colors.textPrimary,
                      ),
                      const CustomSizedBox(height: 4),
                      CustomInkWellContainer(
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            googleMapRoute,
                            arguments: {
                              "defaultLatitude": HiveRepository.getLatitude,
                              "defaultLongitude": HiveRepository.getLongitude,
                              'showAddressForm': true,
                              'screenType':
                                  GoogleMapScreenType.selectLocationOnMap,
                            },
                          ).then((final Object? value) {
                            if (!context.mounted) return;
                            context.read<GetAddressCubit>().fetchAddress();
                            onAddressAdded();
                          });
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomSvgPicture(
                              svgImage: AppAssets.plus,
                              height: 16,
                              width: 16,
                              color: context.colors.iconBrand,
                              avoideResponsive: true,
                            ),
                            const CustomSizedBox(width: 4),
                            CustomText(
                              'addAddress'.translate(context: context),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: context.colors.textBrand,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                } else {
                  final GetAddressModel selectedAddress =
                      resolveSelectedAddress(getAddressState.data);

                  return BlocListener<AddAddressCubit, AddAddressState>(
                    listener: (context, state) {},
                    child: _buildServiceLocationValue(
                      context,
                      value: selectedAddress.address?.toString() ?? '',
                      onTap: () {
                        UiUtils.showBottomSheet(
                          enableDrag: true,
                          isScrollControlled: true,
                          useSafeArea: true,
                          child: AddressBottomSheet(
                            addresses: getAddressState.data,
                            defaultAddress: selectedAddress,
                          ),
                          context: context,
                        ).then((final value) {
                          if (!context.mounted) return;
                          if (value != null &&
                              value['selectedAddress'] != null) {
                            onAddressSelected(value['selectedAddress']);
                          }
                        });
                      },
                    ),
                  );
                }
              }
              if (getAddressState is GetAddressInProgress) {
                return const CustomShimmerLoadingContainer(
                  height: 36,
                  width: double.infinity,
                );
              }
              return const CustomSizedBox();
            },
      ),
    );
  }

  Widget _deliverableOptionRow(
    final BuildContext context,
    final int index,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CustomSvgPicture(
        svgImage: deliverableOptions[index]['image']!,
        height: 20,
        width: 20,
        color: selectedDeliverableOption == deliverableOptions[index]['title']
            ? context.colors.iconPrimary
            : context.colors.iconSecondary,
      ),
      const CustomSizedBox(width: 8),
      CustomText(
        deliverableOptions[index]['title']!.translate(context: context),
        fontSize: 14,
        color: selectedDeliverableOption == deliverableOptions[index]['title']
            ? context.colors.textPrimary
            : context.colors.textSecondary,
      ),
      if (selectedDeliverableOption == deliverableOptions[index]['title']) ...[
        const CustomSizedBox(width: 12),
        CustomSvgPicture(
          svgImage: AppAssets.checkCircleFill,
          height: 20,
          width: 20,
          color: context.colors.iconBrand,
          avoideResponsive: true,
        ),
      ],
    ],
  );

  void _showDeliverableOptionsMenu(final BuildContext context) {
    UiUtils.removeFocus();
    final RenderBox? button =
        deliverablePillKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    if (button == null) {
      return;
    }
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(
          Offset(0, button.size.height + 8),
          ancestor: overlay,
        ),
        button.localToGlobal(
          button.size.bottomRight(const Offset(0, 8)),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<String>(
      context: context,
      position: position,
      color: context.colors.surfacePrimary,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      constraints: const BoxConstraints(minWidth: 162),
      items: [
        for (int i = 0; i < deliverableOptions.length; i++) ...[
          if (i > 0)
            PopupMenuItem<String>(
              enabled: false,
              height: 1,
              padding: EdgeInsets.zero,
              child: Container(height: 1, color: context.colors.borderDefault),
            ),
          PopupMenuItem<String>(
            value: deliverableOptions[i]['title'],
            padding: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: _deliverableOptionRow(context, i),
            ),
          ),
        ],
      ],
    ).then((final String? value) {
      if (value != null) {
        onDeliverableOptionSelected(value);
      }
    });
  }

  Widget _buildDeliverableOptionPill(final BuildContext context) =>
      CustomInkWellContainer(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _showDeliverableOptionsMenu(context),
        child: CustomContainer(
          key: deliverablePillKey,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: context.colors.backgroundSecondary,
          border: Border.all(color: context.colors.borderDefault),
          borderRadius: 8,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomText(
                selectedDeliverableOption.translate(context: context),
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: context.colors.textPrimary,
              ),
              const CustomSizedBox(width: 6),
              CustomSvgPicture(
                svgImage: AppAssets.downArrow,
                height: 14,
                width: 14,
                color: context.colors.iconPrimary,
                avoideResponsive: true,
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(final BuildContext context) {
    if (!showAddress && !showDeliverableOptions) {
      // At-store only provider: no location row or toggle, just billing.
      return CustomContainer(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: context.colors.surfacePrimary,
        child: _buildBillingLocation(context, withTopGap: false),
      );
    }
    final bool canOpenProviderLocation =
        providerLatitude != null && providerLongitude != null;
    void openProviderLocationSheet() {
      if (!canOpenProviderLocation) return;
      UiUtils.showBottomSheet(
        context: context,
        enableDrag: true,
        isScrollControlled: true,
        useSafeArea: true,
        child: ProviderLocationBottomSheet(
          providerAddress: providerAddress ?? '',
          providerLatitude: providerLatitude!,
          providerLongitude: providerLongitude!,
        ),
      );
    }

    return CustomContainer(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: context.colors.surfacePrimary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: showAddress
                    ? _buildAddressSelector(context)
                    : CustomInkWellContainer(
                        onTap: canOpenProviderLocation
                            ? openProviderLocationSheet
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomText(
                              'providerLocation'.translate(context: context),
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: context.colors.textSecondary,
                            ),
                            const CustomSizedBox(height: 4),
                            CustomText(
                              (providerAddress ?? '').isNotEmpty
                                  ? providerAddress!
                                  : 'atStore'.translate(context: context),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              maxLines: 1,
                              color: context.colors.textPrimary,
                            ),
                          ],
                        ),
                      ),
              ),
              if (showDeliverableOptions) ...[
                const CustomSizedBox(width: 12),
                _buildDeliverableOptionPill(context),
              ],
            ],
          ),
          _buildBillingLocation(context),
        ],
      ),
    );
  }
}

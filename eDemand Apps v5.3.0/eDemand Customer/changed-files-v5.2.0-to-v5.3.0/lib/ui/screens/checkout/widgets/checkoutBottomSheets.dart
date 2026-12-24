import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

class AddressBottomSheet extends StatefulWidget {
  const AddressBottomSheet({
    super.key,
    required this.addresses,
    required this.defaultAddress,
  });
  final List<GetAddressModel> addresses;
  final GetAddressModel defaultAddress;
  @override
  State<AddressBottomSheet> createState() => _AddressBottomSheetState();
}

class _AddressBottomSheetState extends State<AddressBottomSheet> {
  String? _deletingAddressId;

  void _onAddAddressTap() {
    Navigator.pushNamed(
      context,
      googleMapRoute,
      arguments: {
        "defaultLatitude": HiveRepository.getLatitude,
        "defaultLongitude": HiveRepository.getLongitude,
        'showAddressForm': true,
        'screenType': GoogleMapScreenType.selectLocationOnMap,
      },
    ).then((final Object? value) {
      if (!mounted) return;
      context.read<GetAddressCubit>().fetchAddress();
      Navigator.pop(context);
    });
  }

  Widget _buildHeader() => Column(
    children: [
      const CustomSizedBox(height: 8),
      Container(
        width: 40,
        height: 8,
        decoration: BoxDecoration(
          color: context.colors.backgroundTertiary,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      const CustomSizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: CustomText(
              'manageLocation'.translate(context: context),
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: context.colors.textPrimary,
            ),
          ),
        ],
      ),
      const CustomSizedBox(height: 16),
      Divider(height: 1, color: context.colors.borderDefault),
    ],
  );

  Widget _buildAddressCard(final GetAddressModel addressData) => AddressCard(
    title: addressData.type!,
    subTitle: addressData.address ?? '',
    value: addressData.id!,
    addressData: addressData,
    isDeleting: _deletingAddressId == addressData.id,
    onDeleteTap: () {
      setState(() => _deletingAddressId = addressData.id);
      context.read<DeleteAddressCubit>().deleteAddress(addressData.id!);
    },
    onChanged: (final Object? selectedValue) {
      Navigator.pop(context, {'selectedAddress': addressData});
    },
  );

  Widget _buildAddressCards(final List<GetAddressModel> addresses) {
    final List<Widget> cards = addresses.map(_buildAddressCard).toList();
    if (ResponsiveHelper.isTabletDevice(context)) {
      return EqualHeightGrid(children: cards);
    }
    return Column(
      children: [
        for (int index = 0; index < cards.length; index++) ...[
          if (index > 0) const CustomSizedBox(height: 12),
          cards[index],
        ],
      ],
    );
  }

  Widget _buildAddressList() => BlocBuilder<GetAddressCubit, GetAddressState>(
    builder: (context, getAddressState) {
      List<GetAddressModel> addresses = widget.addresses;

      if (getAddressState is GetAddressSuccess) {
        addresses = getAddressState.data;
      }

      if (addresses.isEmpty) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: _buildAddressCards(addresses),
      );
    },
  );

  Widget _buildFooter() => ClipShadowBottom(
    child: CustomContainer(
      color: context.colors.surfacePrimary,
      padding: const EdgeInsets.all(
        16,
      ).copyWith(bottom: 16 + MediaQuery.viewPaddingOf(context).bottom),
      boxShadow: [
        BoxShadow(
          blurRadius: 16,
          offset: const Offset(0, -2),
          color: context.colors.overlayFooterShadow,
        ),
      ],
      child: AddAddressContainer(onTap: _onAddAddressTap),
    ),
  );

  @override
  Widget build(final BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<AddAddressCubit, AddAddressState>(
        listener: (context, addAddressState) {
          if (addAddressState is AddAddressSuccess) {
            context.read<GetAddressCubit>().fetchAddress();
          }
        },
      ),
      BlocListener<DeleteAddressCubit, DeleteAddressState>(
        listener: (context, deleteAddressState) {
          if (deleteAddressState is DeleteAddressSuccess) {
            setState(() => _deletingAddressId = null);
            context.read<GetAddressCubit>().fetchAddress();
          } else if (deleteAddressState is DeleteAddressFail) {
            setState(() => _deletingAddressId = null);
          }
        },
      ),
    ],
    child: CustomContainer(
      color: context.colors.surfacePrimary,
      borderRadiusStyle: const BorderRadius.vertical(top: Radius.circular(16)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildHeader(),
            ),
            _buildAddressList(),
            _buildFooter(),
          ],
        ),
      ),
    ),
  );
}

class ProviderInstructionBottomSheet extends StatefulWidget {
  const ProviderInstructionBottomSheet({super.key, this.initialInstruction});

  final String? initialInstruction;

  bool get isEdit => (initialInstruction ?? '').trim().isNotEmpty;

  @override
  State<ProviderInstructionBottomSheet> createState() =>
      _ProviderInstructionBottomSheetState();
}

class _ProviderInstructionBottomSheetState
    extends State<ProviderInstructionBottomSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialInstruction,
  );

  Widget _buildHeader() => Column(
    children: [
      const CustomSizedBox(height: 8),
      Container(
        width: 40,
        height: 8,
        decoration: BoxDecoration(
          color: context.colors.backgroundTertiary,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      const CustomSizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: CustomText(
              (widget.isEdit
                      ? 'editInstructionForProvider'
                      : 'writeInstructionForProvider')
                  .translate(context: context),
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: context.colors.textPrimary,
            ),
          ),
        ],
      ),
      const CustomSizedBox(height: 16),
      Divider(height: 1, color: context.colors.borderDefault),
    ],
  );

  Widget _buildInputField() => TextFormField(
    controller: _controller,
    autofocus: false,
    minLines: 5,
    maxLines: 8,
    style: TextStyle(fontSize: 14, color: context.colors.textPrimary),
    decoration: InputDecoration(
      filled: true,
      fillColor: context.colors.backgroundSecondary,
      hintText: 'writeInstruction'.translate(context: context),
      hintStyle: TextStyle(fontSize: 14, color: context.colors.textTertiary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: context.colors.borderDefault),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: context.colors.borderDefault),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: context.colors.borderBrand),
      ),
    ),
  );

  Widget _buildFooter() => ClipShadowBottom(
    child: CustomContainer(
      color: context.colors.surfacePrimary,
      padding: const EdgeInsets.all(
        16,
      ).copyWith(bottom: 16 + MediaQuery.viewPaddingOf(context).bottom),
      boxShadow: [
        BoxShadow(
          blurRadius: 16,
          offset: const Offset(0, -2),
          color: context.colors.overlayFooterShadow,
        ),
      ],
      child: CustomRoundedButton(
        buttonTitle: (widget.isEdit ? 'updateInstruction' : 'addInstruction')
            .translate(context: context),
        showBorder: false,
        widthPercentage: 1,
        backgroundColor: context.colors.backgroundBrand,
        radius: UiUtils.borderRadiusOf12,
        textSize: 16,
        fontWeight: FontWeight.w500,
        onTap: () {
          final String instruction = _controller.text.trim();
          Navigator.pop(context, instruction);
        },
      ),
    ),
  );

  @override
  Widget build(final BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: CustomContainer(
      color: context.colors.surfacePrimary,
      borderRadiusStyle: const BorderRadius.vertical(top: Radius.circular(16)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildHeader(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: _buildInputField(),
            ),
            _buildFooter(),
          ],
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class ProviderLocationBottomSheet extends StatelessWidget {
  const ProviderLocationBottomSheet({
    super.key,
    required this.providerAddress,
    required this.providerLatitude,
    required this.providerLongitude,
  });

  final String providerAddress;
  final double providerLatitude;
  final double providerLongitude;

  Widget _buildHeader(final BuildContext context) => Column(
    children: [
      const CustomSizedBox(height: 8),
      Container(
        width: 40,
        height: 8,
        decoration: BoxDecoration(
          color: context.colors.backgroundTertiary,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      const CustomSizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: CustomText(
              'location'.translate(context: context),
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: context.colors.textPrimary,
            ),
          ),
        ],
      ),
      const CustomSizedBox(height: 16),
      Divider(height: 1, color: context.colors.borderDefault),
    ],
  );

  Widget _buildProviderLocationCard(final BuildContext context) =>
      CustomContainer(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        color: context.colors.surfacePrimary,
        border: Border.all(color: context.colors.borderDefault),
        borderRadius: 12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CustomContainer(
                  padding: const EdgeInsets.all(8),
                  color: context.colors.backgroundSecondary,
                  borderRadius: 8,
                  child: CustomSvgPicture(
                    svgImage: AppAssets.storeOutline,
                    color: context.colors.iconPrimary,
                    height: 24,
                    width: 24,
                    avoideResponsive: true,
                  ),
                ),
                const CustomSizedBox(width: 12),
                Expanded(
                  child: CustomText(
                    'providerLocation'.translate(context: context),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                ),
              ],
            ),
            const CustomSizedBox(height: 12),
            CustomText(
              providerAddress,
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: context.colors.textSecondary,
            ),
          ],
        ),
      );

  Widget _buildFooter(final BuildContext context) => ClipShadowBottom(
    child: CustomContainer(
      color: context.colors.surfacePrimary,
      padding: const EdgeInsets.all(
        16,
      ).copyWith(bottom: 16 + MediaQuery.viewPaddingOf(context).bottom),
      boxShadow: [
        BoxShadow(
          blurRadius: 16,
          offset: const Offset(0, -2),
          color: context.colors.overlayFooterShadow,
        ),
      ],
      child: CustomRoundedButton(
        buttonTitle: 'getDirection'.translate(context: context),
        showBorder: false,
        widthPercentage: 1,
        backgroundColor: context.colors.backgroundBrand,
        radius: UiUtils.borderRadiusOf12,
        textSize: 16,
        fontWeight: FontWeight.w500,
        onTap: () {
          Navigator.pop(context);
          UiUtils.openMap(
            context,
            latitude: providerLatitude,
            longitude: providerLongitude,
          );
        },
      ),
    ),
  );

  @override
  Widget build(final BuildContext context) => CustomContainer(
    color: context.colors.surfacePrimary,
    borderRadiusStyle: const BorderRadius.vertical(top: Radius.circular(16)),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildHeader(context),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: _buildProviderLocationCard(context),
        ),
        _buildFooter(context),
      ],
    ),
  );
}

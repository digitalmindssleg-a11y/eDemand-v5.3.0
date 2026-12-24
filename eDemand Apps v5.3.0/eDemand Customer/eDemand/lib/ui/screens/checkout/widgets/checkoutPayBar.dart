import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

import 'checkoutPaymentMethodPill.dart';

class CheckoutPayBar extends StatelessWidget {
  const CheckoutPayBar({
    required this.isFrom,
    required this.providerId,
    required this.availabilityProviderId,
    required this.orderId,
    required this.customJobRequestId,
    required this.bidder,
    required this.selectedDate,
    required this.selectedTime,
    required this.selectedAddress,
    required this.isDoorstepSelected,
    required this.selectedPaymentMethod,
    required this.enabledPaymentMethods,
    required this.paymentButtonName,
    required this.isLocationUnavailableAtDoorstep,
    required this.getOnlinePaymentAmount,
    required this.onPaymentMethodSelected,
    required this.onPlaceOrder,
    required this.onOrderPlaced,
    super.key,
  });

  final String isFrom;
  final String providerId;
  final String? availabilityProviderId;
  final String? orderId;
  final String? customJobRequestId;
  final BidProvider? bidder;
  final dynamic selectedDate;
  final dynamic selectedTime;
  final GetAddressModel? selectedAddress;
  final bool isDoorstepSelected;
  final String? selectedPaymentMethod;
  final List<Map<String, dynamic>> enabledPaymentMethods;
  final ValueNotifier<String> paymentButtonName;
  final ValueNotifier<bool> isLocationUnavailableAtDoorstep;

  /// Evaluated at build time so it always reflects the latest promo/cart.
  final double Function() getOnlinePaymentAmount;
  final ValueChanged<String> onPaymentMethodSelected;

  /// Places the order. Called once validation (time slot etc.) passes.
  final VoidCallback onPlaceOrder;

  /// Called when the backend accepted the order, to start payment.
  final ValueChanged<PlaceOrderSuccess> onOrderPlaced;

  bool get _isCustomJobRequest => isFrom == "customJobRequest";

  bool _computeShowPaymentOptions(final BuildContext context) {
    final SystemSettingCubit settings = context.read<SystemSettingCubit>();
    final bool isPayLaterAllowed = _isCustomJobRequest
        ? settings.isPayLaterAllowedGlobally
        : context.read<CartCubit>().isPayLaterAllowed(isFrom: isFrom) &&
              settings.isPayLaterAllowedGlobally;

    final bool isOnlinePaymentAllowed = _isCustomJobRequest
        ? settings.isOnlinePaymentAllowedGlobally
        : context.read<CartCubit>().isOnlinePaymentAllowed(isFrom: isFrom);

    final bool isMoreThanOnePaymentGatewayEnabled = settings
        .isMoreThanOnePaymentGatewayEnabled();

    return (_isCustomJobRequest &&
            isPayLaterAllowed &&
            isOnlinePaymentAllowed) ||
        (_isCustomJobRequest &&
            isOnlinePaymentAllowed &&
            isMoreThanOnePaymentGatewayEnabled) ||
        (!_isCustomJobRequest && isPayLaterAllowed && isOnlinePaymentAllowed) ||
        (!_isCustomJobRequest &&
            isOnlinePaymentAllowed &&
            isMoreThanOnePaymentGatewayEnabled);
  }

  void _onPlaceOrderStateChanged(
    final BuildContext context,
    final PlaceOrderState state,
  ) {
    if (state is PlaceOrderSuccess) {
      if (!state.isError) {
        onOrderPlaced(state);
      } else {
        UiUtils.showMessage(
          context,
          state.message.translate(context: context),
          ToastificationType.error,
        );
      }
    }
    if (state is PlaceOrderFailure) {
      UiUtils.showMessage(
        context,
        state.errorMessage.translate(context: context),
        ToastificationType.error,
      );
    }
  }

  void _onAvailabilityStateChanged(
    final BuildContext context,
    final CheckProviderAvailabilityState state,
  ) {
    if (state is CheckProviderAvailabilityFetchSuccess) {
      isLocationUnavailableAtDoorstep.value = state.error;
      if (state.error) {
        UiUtils.showMessage(
          context,
          'serviceNotAvailableAtSelectedAddress'.translate(context: context),
          ToastificationType.warning,
        );
      } else if (selectedDate != null && selectedTime != null) {
        context.read<ValidateCustomTimeCubit>().validateCustomTime(
          providerId: providerId,
          selectedDate: selectedDate,
          selectedTime: selectedTime,
          orderId: orderId,
          customJobRequestId: customJobRequestId,
        );
      }
    } else if (state is CheckProviderAvailabilityFetchFailure) {
      isLocationUnavailableAtDoorstep.value = true;
      UiUtils.showMessage(
        context,
        state.errorMessage,
        ToastificationType.error,
      );
    }
  }

  void _onValidateTimeStateChanged(
    final BuildContext context,
    final ValidateCustomTimeState state,
  ) {
    if (state is ValidateCustomTimeSuccess) {
      if (!state.error) {
        onPlaceOrder();
      } else {
        UiUtils.showMessage(context, state.message, ToastificationType.error);
      }
    } else if (state is ValidateCustomTimeFailure) {
      UiUtils.showMessage(
        context,
        state.errorMessage,
        ToastificationType.error,
      );
    }
  }

  void _onPayTap(
    final BuildContext context, {
    required final bool isValidating,
  }) {
    if (isValidating) return;

    if (selectedTime == null || selectedDate == null) {
      UiUtils.showMessage(
        context,
        'pleaseSelectDateAndTime'.translate(context: context),
        ToastificationType.warning,
      );
      return;
    }

    final String latitude = selectedAddress?.lattitude.toString() ?? '';
    final String longitude = selectedAddress?.longitude.toString() ?? '';

    if (context.read<MyRequestCartCubit>().checkAtDoorstepProviderAvailable(
          isFrom: isFrom,
        ) &&
        isDoorstepSelected) {
      if (selectedAddress == null) {
        UiUtils.showMessage(
          context,
          'pleaseSelectAddress'.translate(context: context),
          ToastificationType.warning,
        );
      } else {
        context
            .read<CheckProviderAvailabilityCubit>()
            .checkProviderAvailability(
              customJobRequestId: bidder?.customJobRequestId,
              bidderId: bidder?.providerId.toString(),
              isAuthTokenRequired: true,
              checkingAtCheckOut: '1',
              providerId: availabilityProviderId,
              addressId: selectedAddress?.id,
              latitude: latitude,
              longitude: longitude,
            );
      }
    } else if (!_isCustomJobRequest &&
        context.read<CartCubit>().checkAtDoorstepProviderAvailable(
          isFrom: isFrom,
        ) &&
        isDoorstepSelected) {
      if (selectedAddress == null) {
        UiUtils.showMessage(
          context,
          'pleaseSelectAddress'.translate(context: context),
          ToastificationType.warning,
        );
      } else {
        context
            .read<CheckProviderAvailabilityCubit>()
            .checkProviderAvailability(
              orderId: orderId,
              isAuthTokenRequired: true,
              checkingAtCheckOut: '1',
              providerId: availabilityProviderId,
              addressId: selectedAddress?.id,
              latitude: latitude,
              longitude: longitude,
            );
      }
    } else {
      onPlaceOrder();
    }
  }

  Widget _footer(final BuildContext context, {required final Widget child}) =>
      CustomContainer(
        boxShadow: [
          BoxShadow(
            blurRadius: 16,
            offset: const Offset(0, 2),
            color: context.colors.overlayFooterShadow,
          ),
        ],
        color: context.colors.surfacePrimary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: child,
      );

  @override
  Widget build(final BuildContext context) {
    final bool isCartDataReady = _isCustomJobRequest
        ? context.watch<MyRequestCartCubit>().state is MyRequestCartSuccess
        : context.watch<CartCubit>().state is CartFetchSuccess;

    if (!isCartDataReady) {
      return _footer(
        context,
        child: CustomShimmerLoadingContainer(
          height: 48,
          width: context.screenWidth,
          borderRadius: UiUtils.borderRadiusOf12,
        ),
      );
    }

    return BlocConsumer<PlaceOrderCubit, PlaceOrderState>(
      listener: _onPlaceOrderStateChanged,
      builder: (context, placeOrderState) =>
          BlocConsumer<
            CheckProviderAvailabilityCubit,
            CheckProviderAvailabilityState
          >(
            listener: _onAvailabilityStateChanged,
            builder: (final context, final availabilityState) =>
                BlocConsumer<ValidateCustomTimeCubit, ValidateCustomTimeState>(
                  listener: _onValidateTimeStateChanged,
                  builder: (final context, final validateTimeState) {
                    final bool showPaymentOptionsPill =
                        _computeShowPaymentOptions(context) &&
                        enabledPaymentMethods.isNotEmpty;
                    final bool isValidating =
                        validateTimeState is ValidateCustomTimeInProgress ||
                        availabilityState
                            is CheckProviderAvailabilityFetchInProgress;
                    return _footer(
                      context,
                      child: ValueListenableBuilder(
                        valueListenable: paymentButtonName,
                        builder: (context, value, _) {
                          final Widget payButton = CustomRoundedButton(
                            onTap: () =>
                                _onPayTap(context, isValidating: isValidating),
                            widthPercentage: 1,
                            backgroundColor: context.colors.backgroundBrand,
                            buttonTitle: selectedPaymentMethod == "cod"
                                ? 'bookService'.translate(context: context)
                                : '${'pay'.translate(context: context)} ${getOnlinePaymentAmount().toStringAsFixed(2).countryPriceFormat(context)}',
                            showBorder: false,
                            radius: UiUtils.borderRadiusOf12,
                            textSize: 16,
                            fontWeight: FontWeight.w500,
                            child:
                                placeOrderState is PlaceOrderInProgress ||
                                    isValidating
                                ? Center(
                                    child: CustomCircularProgressIndicator(
                                      color: context.colors.textInverseLight,
                                    ),
                                  )
                                : null,
                          );
                          if (!showPaymentOptionsPill) return payButton;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              CheckoutPaymentMethodPill(
                                enabledPaymentMethods: enabledPaymentMethods,
                                selectedPaymentMethod: selectedPaymentMethod,
                                onMethodSelected: onPaymentMethodSelected,
                              ),
                              const CustomSizedBox(width: 12),
                              Expanded(child: payButton),
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),
          ),
    );
  }
}

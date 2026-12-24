import 'package:e_demand/app/generalImports.dart';
import 'package:e_demand/ui/screens/bookingsDetails/paymentGatewayManager.dart';
import 'package:flutter/material.dart';

class AdditionalPaymentController {
  AdditionalPaymentController({
    required this.getBooking,
    required this.getTotalAdditionalCharge,
  });

  final BookingDetailModel Function() getBooking;
  final String Function() getTotalAdditionalCharge;

  final ValueNotifier<String> buttonName = ValueNotifier('');
  final ValueNotifier<bool> isLoading = ValueNotifier(false);

  List<Map<String, dynamic>> enabledPaymentMethods = [];
  String selectedPaymentMethod = '';

  PaymentGatewayManager? _paymentManager;

  Future<void> startPayment(final BuildContext context) async {
    if (isLoading.value) return;
    isLoading.value = true;
    final BookingDetailModel booking = getBooking();
    ClarityService.logAction(ClarityActions.paymentStarted, {
      'order_id': booking.id ?? '',
      'payment_method': selectedPaymentMethod,
      'additional_charge_total': getTotalAdditionalCharge(),
    });
    _paymentManager?.dispose();
    _paymentManager = PaymentGatewayManager(
      placedOrderId: booking.id ?? '',
      context: context,
      paymentGatewaySetting: context
          .read<SystemSettingCubit>()
          .paymentGatewaysSettings,
    );

    if (selectedPaymentMethod == 'razorpay' ||
        selectedPaymentMethod == 'stripe' ||
        selectedPaymentMethod == 'cashfree') {
      await _processDirectPayment(getTotalAdditionalCharge());
    } else if (selectedPaymentMethod == 'cod') {
      await _processDirectPayment(getTotalAdditionalCharge());
    } else {
      await context.read<AddTransactionCubit>().addTransaction(
        status: 'pending',
        orderID: booking.id ?? '',
        isAdditionalCharge: '1',
        paymentGatewayName: selectedPaymentMethod,
      );
    }
    isLoading.value = false;
  }

  /// Continues a redirect-style gateway once the pending transaction exists.
  Future<void> processPayment({
    required final AddTransactionSuccess state,
    required final String? totalAdditionalCharge,
  }) async {
    String? paymentUrl;

    switch (selectedPaymentMethod) {
      case 'paystack':
        paymentUrl = state.paystackUrl;
        break;
      case 'flutterwave':
        paymentUrl = state.flutterwaveUrl;
        break;
      case 'paypal':
        paymentUrl = state.paypalUrl;
        break;
      case 'xendit':
        paymentUrl = state.xenditUrl;
        break;
    }

    if (paymentUrl != null && paymentUrl.isNotEmpty) {
      ClarityService.logAction(ClarityActions.paymentGatewayRedirected, {
        'order_id': getBooking().id ?? '',
        'payment_method': selectedPaymentMethod,
        'amount': totalAdditionalCharge ?? '',
      });
      await _paymentManager?.processPayment(
        paymentMethod: selectedPaymentMethod,
        amount: double.parse(
          totalAdditionalCharge == '' ? '0' : totalAdditionalCharge ?? '0',
        ),
        orderId: getBooking().id ?? '',
        paymentUrl: paymentUrl,
      );
    }
  }

  Future<void> _processDirectPayment(
    final String? totalAdditionalCharge,
  ) async {
    ClarityService.logAction(ClarityActions.paymentGatewayRedirected, {
      'order_id': getBooking().id ?? '',
      'payment_method': selectedPaymentMethod,
      'amount': totalAdditionalCharge ?? '',
      'flow': 'direct',
    });
    await _paymentManager?.processPayment(
      paymentMethod: selectedPaymentMethod,
      amount: double.parse(
        totalAdditionalCharge == '' ? '0' : totalAdditionalCharge ?? '0',
      ),
      orderId: getBooking().id ?? '',
    );
  }

  void dispose() {
    _paymentManager?.dispose();
    buttonName.dispose();
  }
}

class BookingAdditionalPaymentSheet extends StatelessWidget {
  const BookingAdditionalPaymentSheet({required this.controller, super.key});

  final AdditionalPaymentController controller;

  void _onMethodSelected(
    final BuildContext context,
    final StateSetter setState,
    final Object? selectedValue,
  ) {
    setState(() {
      controller.selectedPaymentMethod = selectedValue.toString();
      if (selectedValue.toString() == 'cod') {
        controller.buttonName.value = 'payWithCash'.translate(context: context);
      } else {
        controller.buttonName.value = 'makePayment'.translate(context: context);
      }
    });
    final BookingDetailModel booking = controller.getBooking();
    ClarityService.logAction(ClarityActions.paymentMethodSelected, {
      'order_id': booking.id ?? '',
      'selected_method': selectedValue.toString(),
      'current_method': booking.paymentMethod ?? '',
    });
    ClarityService.setTag('payment_method', selectedValue.toString());
  }

  Widget _buildPayButton() {
    return BlocConsumer<AddTransactionCubit, AddTransactionState>(
      listener: (context, state) {
        if (state is AddTransactionSuccess) {
          final totalAdditionalCharge = controller.getTotalAdditionalCharge();
          controller.isLoading.value = true;
          controller
              .processPayment(
                state: state,
                totalAdditionalCharge: totalAdditionalCharge,
              )
              .then((value) {
                controller.isLoading.value = false;
              });
        }
      },
      builder: (context, state) {
        return ValueListenableBuilder(
          valueListenable: controller.buttonName,
          builder: (context, String value, _) {
            return ValueListenableBuilder(
              valueListenable: controller.isLoading,
              builder: (context, isLoading, _) {
                return CustomRoundedButton(
                  buttonTitle: value,
                  showBorder: true,
                  widthPercentage: 1,
                  backgroundColor: context.colors.backgroundBrand,
                  onTap: () => controller.startPayment(context),
                  child: isLoading
                      ? Center(
                          child: CustomCircularProgressIndicator(
                            color: context.colors.textInverseLight,
                          ),
                        )
                      : null,
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(final BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return Column(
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
                'payAdditionalCharges'.translate(context: context),
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: context.colors.textPrimary,
              ),
              const CustomSizedBox(height: 16),
              Divider(height: 1, color: context.colors.borderDefault),
              const CustomSizedBox(height: 16),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: controller.enabledPaymentMethods.length,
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
                  final Map<String, dynamic> paymentMethod =
                      controller.enabledPaymentMethods[index];
                  return CustomRadioOptionsWidget(
                    image: paymentMethod['image']!,
                    title: paymentMethod['title']!,
                    value: paymentMethod['paymentType']!,
                    groupValue: controller.selectedPaymentMethod,
                    applyAccentColor: false,
                    onChanged: (final Object? selectedValue) =>
                        _onMethodSelected(context, setState, selectedValue),
                  );
                },
              ),
              const CustomSizedBox(height: 16),
              if (controller.buttonName.value != '') _buildPayButton(),
            ],
          );
        },
      ),
    );
  }
}

import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfexceptions.dart';

typedef CheckoutAnalyticsPayloadBuilder =
    Map<String, Object?> Function({
      String? paymentMethod,
      String? paymentAmount,
    });

/// Opens the online payment gateways (Razorpay, Stripe, Cashfree and the
/// webview based ones) for the checkout screen and reports the outcome back
/// through [onPaymentResult].
///
/// It holds no checkout state of its own: everything it needs from the screen
/// (context, settings, analytics payload, order total) is handed in as
/// callbacks so the screen stays the single owner of that state.
class CheckoutPaymentGateway {
  CheckoutPaymentGateway({
    required this.getContext,
    required this.isMounted,
    required this.getSettings,
    required this.buildAnalyticsPayload,
    required this.getCurrentTotalAmount,
    required this.onPaymentResult,
    required this.isPaymentProcessing,
  });

  final BuildContext Function() getContext;
  final bool Function() isMounted;
  final PaymentGatewaysSettings? Function() getSettings;
  final CheckoutAnalyticsPayloadBuilder buildAnalyticsPayload;
  final String Function() getCurrentTotalAmount;

  /// Called once a gateway finishes. [isPending] is only set for Cashfree
  /// orders that are still being processed.
  final void Function({required bool isSuccess, bool isPending})
  onPaymentResult;

  /// Flipped while Stripe's sheet is open so the screen can block back.
  final ValueNotifier<bool> isPaymentProcessing;

  final Razorpay _razorpay = Razorpay();
  final CFPaymentGatewayService _cfPaymentGatewayService =
      CFPaymentGatewayService();

  void init() {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handleRazorPayPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleRazorPayPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleRazorPayExternalWallet);
    _cfPaymentGatewayService.setCallback(
      _handleCashfreePaymentSuccess,
      _handleCashfreePaymentError,
    );
  }

  void dispose() => _razorpay.clear();

  /// Starts the gateway matching [paymentMethod] for an order that was just
  /// placed. [amount] is the online amount to charge.
  void startPayment({
    required final String? paymentMethod,
    required final double amount,
    required final PlaceOrderSuccess order,
  }) {
    ClarityService.logAction(
      ClarityActions.paymentStarted,
      buildAnalyticsPayload(
        paymentMethod: paymentMethod,
        paymentAmount: amount.toString(),
      ),
    );
    ClarityService.setTag('payment_method', paymentMethod ?? '');

    if (paymentMethod == 'stripe') {
      _openStripe(orderAmount: amount, placedOrderId: order.orderId);
    } else if (paymentMethod == 'razorpay') {
      _openRazorPay(
        orderAmount: amount,
        placedOrderId: order.orderId,
        razorpayOrderId: order.razorpayOrderId,
      );
    } else if (paymentMethod == 'paystack') {
      _openWebview(
        webviewLink: order.paystackLink,
        paymentMethod: paymentMethod,
      );
    } else if (paymentMethod == 'flutterwave') {
      _openWebview(
        webviewLink: order.flutterwaveLink,
        paymentMethod: paymentMethod,
      );
    } else if (paymentMethod == 'paypal') {
      _openWebview(webviewLink: order.paypalLink, paymentMethod: paymentMethod);
    } else if (paymentMethod == 'xendit') {
      _openWebview(webviewLink: order.xenditLink, paymentMethod: paymentMethod);
    } else if (paymentMethod == 'cashfree') {
      _openCashfree(
        orderAmount: amount,
        localOrderId: order.orderId,
        cashfreePaymentSessionId: order.cashfreePaymentSessionId,
        cashfreeOrderId: order.cashfreeOrderId,
      );
    } else {
      UiUtils.showMessage(
        getContext(),
        'onlinePaymentNotAvailableNow'.translate(context: getContext()),
        ToastificationType.warning,
      );
    }
  }

  // ----------------------------------- Cashfree -----------------------------

  Future<void> _handleCashfreePaymentSuccess(final String cfOrderId) async {
    final CashfreeOrderStatus status = await CartRepository()
        .getCashfreeOrderStatus(orderId: cfOrderId);
    onPaymentResult(
      isSuccess: status == CashfreeOrderStatus.paid,
      isPending: status == CashfreeOrderStatus.pending,
    );
  }

  void _handleCashfreePaymentError(
    final CFErrorResponse errorResponse,
    final String cfOrderId,
  ) {
    onPaymentResult(isSuccess: false);
  }

  Future<void> _openCashfree({
    required final double orderAmount,
    required final String localOrderId,
    required final String cashfreePaymentSessionId,
    required final String cashfreeOrderId,
  }) async {
    final BuildContext context = getContext();
    try {
      ClarityService.logAction(
        ClarityActions.paymentGatewayRedirected,
        buildAnalyticsPayload(
          paymentMethod: 'cashfree',
          paymentAmount: orderAmount.toString(),
        ),
      );
      ClarityService.setTag('payment_gateway', 'cashfree');

      if (cashfreePaymentSessionId.isEmpty) {
        UiUtils.showMessage(
          context,
          'onlinePaymentNotAvailableNow'.translate(context: context),
          ToastificationType.warning,
        );
        return;
      }

      final CFEnvironment cfEnvironment =
          (getSettings()?.cashfreeEnvironment ?? '').toLowerCase() ==
              'production'
          ? CFEnvironment.PRODUCTION
          : CFEnvironment.SANDBOX;

      final CFSession session = CFSessionBuilder()
          .setEnvironment(cfEnvironment)
          .setOrderId(
            cashfreeOrderId.isNotEmpty ? cashfreeOrderId : localOrderId,
          )
          .setPaymentSessionId(cashfreePaymentSessionId)
          .build();

      final cfWebCheckout = CFWebCheckoutPaymentBuilder()
          .setSession(session)
          .build();

      _cfPaymentGatewayService.doPayment(cfWebCheckout);
    } on CFException catch (e) {
      UiUtils.showMessage(context, e.message, ToastificationType.error);
      onPaymentResult(isSuccess: false);
    } catch (e) {
      UiUtils.showMessage(
        context,
        'paymentFailure'.translate(context: context),
        ToastificationType.error,
      );
      onPaymentResult(isSuccess: false);
    }
  }

  // ----------------------------------- Razorpay -----------------------------

  void _handleRazorPayPaymentSuccess(final PaymentSuccessResponse response) {
    onPaymentResult(isSuccess: true);
  }

  void _handleRazorPayPaymentError(final PaymentFailureResponse response) {
    onPaymentResult(isSuccess: false);
  }

  void _handleRazorPayExternalWallet(final ExternalWalletResponse response) {}

  void _openRazorPay({
    required final double orderAmount,
    required final String placedOrderId,
    required final String razorpayOrderId,
  }) {
    final PaymentGatewaysSettings settings = getSettings()!;
    ClarityService.logAction(
      ClarityActions.paymentGatewayRedirected,
      buildAnalyticsPayload(
        paymentMethod: 'razorpay',
        paymentAmount: orderAmount.toString(),
      ),
    );
    ClarityService.setTag('payment_gateway', 'razorpay');
    final options = <String, Object?>{
      'key': settings.razorpayKey,
      //this should be come from server
      'amount': (orderAmount * 100).toInt(),
      'name': appName,
      'description': '',
      'currency': settings.razorpayCurrency,
      'notes': {'order_id': placedOrderId},
      'order_id': razorpayOrderId,
    };

    _razorpay.open(options);
  }

  // ----------------------------------- Stripe -------------------------------

  Future<void> _openStripe({
    required final double orderAmount,
    required final String placedOrderId,
  }) async {
    try {
      //to disable back button
      isPaymentProcessing.value = true;
      ClarityService.logAction(
        ClarityActions.paymentGatewayRedirected,
        buildAnalyticsPayload(
          paymentMethod: 'stripe',
          paymentAmount: orderAmount.toString(),
        ),
      );
      ClarityService.setTag('payment_gateway', 'stripe');
      final PaymentGatewaysSettings settings = getSettings()!;
      StripeService.init(settings.stripePublishableKey, settings.stripeMode);

      final response = await StripeService.payWithPaymentSheet(
        orderId: placedOrderId,
      );
      //to enable back button
      isPaymentProcessing.value = false;

      onPaymentResult(isSuccess: response.status == 'succeeded');
    } catch (e) {
      isPaymentProcessing.value = false;
      if (!isMounted()) return;
      UiUtils.showMessage(getContext(), e.toString(), ToastificationType.error);
    }
  }

  // ----------------------------------- Webview gateways ---------------------

  void _openWebview({
    required final String webviewLink,
    required final String? paymentMethod,
  }) {
    ClarityService.logAction(ClarityActions.paymentGatewayRedirected, {
      ...buildAnalyticsPayload(
        paymentMethod: paymentMethod,
        paymentAmount: getCurrentTotalAmount(),
      ),
    });
    ClarityService.setTag('payment_gateway', paymentMethod ?? 'webview');
    Navigator.pushNamed(
      getContext(),
      webviewPaymentScreen,
      arguments: {'paymentURL': webviewLink},
    ).then((final Object? value) {
      final parameter = value as Map;
      if (parameter['paymentStatus'] == 'Completed') {
        onPaymentResult(isSuccess: true);
      } else if (parameter['paymentStatus'] == 'Failed') {
        onPaymentResult(isSuccess: false);
      }
    });
  }
}

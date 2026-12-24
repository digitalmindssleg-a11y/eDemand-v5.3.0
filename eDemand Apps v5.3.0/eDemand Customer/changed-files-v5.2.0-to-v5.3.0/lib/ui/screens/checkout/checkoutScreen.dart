import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'; // ignore_for_file: prefer_typing_uninitialized_variables

import 'services/checkoutPaymentGateway.dart';
import 'widgets/checkoutAppBar.dart';
import 'widgets/checkoutBillSection.dart';
import 'widgets/checkoutDateSelector.dart';
import 'widgets/checkoutInstructionWidgets.dart';
import 'widgets/checkoutPayBar.dart';
import 'widgets/checkoutPromoSection.dart';
import 'widgets/checkoutServiceLocationSection.dart';
import 'widgets/checkoutServicesCard.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    required this.companyName,
    required this.providerAdvanceBookingDays,
    required this.providerName,
    required this.providerId,
    final Key? key,
    required this.isFrom,
    this.orderID,
    this.customJobRequestId,
    this.bidder,
    this.cartFromProvider,
    this.cartId,
  }) : super(key: key);

  final String providerName;
  final String isFrom;
  final String providerId;
  final String companyName;
  final String providerAdvanceBookingDays;
  final String? orderID;
  final String? customJobRequestId;
  final BidProvider? bidder;
  final bool? cartFromProvider;
  final String? cartId;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();

  static Route route(final RouteSettings routeSettings) {
    final arguments = routeSettings.arguments as Map;
    return CupertinoPageRoute(
      builder: (final BuildContext context) => Builder(
        builder: (final context) => MultiBlocProvider(
          providers: [
            BlocProvider<PlaceOrderCubit>(
              create: (final BuildContext context) =>
                  PlaceOrderCubit(cartRepository: CartRepository()),
            ),
            BlocProvider(
              create: (context) =>
                  AddTransactionCubit(bookingRepository: BookingRepository()),
            ),
            BlocProvider<ValidateCustomTimeCubit>(
              create: (context) =>
                  ValidateCustomTimeCubit(cartRepository: CartRepository()),
            ),
            BlocProvider<CheckProviderAvailabilityCubit>(
              create: (final BuildContext context) =>
                  CheckProviderAvailabilityCubit(
                    providerRepository: ProviderRepository(),
                  ),
            ),
            BlocProvider<RequestAreaCoverageCubit>(
              create: (final BuildContext context) => RequestAreaCoverageCubit(
                providerRepository: ProviderRepository(),
              ),
            ),
            BlocProvider<ValidatePromocodeCubit>(
              create: (final BuildContext context) =>
                  ValidatePromocodeCubit(cartRepository: CartRepository()),
            ),
          ],
          child: CheckoutScreen(
            orderID: arguments["orderID"],
            customJobRequestId: arguments["customJobRequestId"],
            companyName: arguments["companyName"] ?? '',
            isFrom: arguments["isFrom"] ?? '',
            providerName: arguments['providerName'] ?? '',
            providerId: arguments['providerId'] ?? '',
            providerAdvanceBookingDays:
                arguments['providerAdvanceBookingDays'] ?? '',
            bidder: arguments['bidder'],
            cartFromProvider: arguments['cartFromProvider'] ?? false,
            cartId: arguments['cartId'],
          ),
        ),
      ),
    );
  }
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  ValueNotifier<bool> isPaymentProcessing = ValueNotifier<bool>(false);

  PaymentGatewaysSettings? paymentGatewaySetting;
  String? placedOrderId;
  StreamSubscription? _cartSubscription;
  int? selectedAddressIndex;
  GetAddressModel? selectedAddress;
  String? _lastCheckedProviderAvailabilityKey;

  /// Address id the custom job's get_cart pricing was last requested for ('' =
  /// none, priced from coordinates), so a changed address triggers a reprice.
  String? _customJobPricedFor;
  final ValueNotifier<bool> _isLocationUnavailableAtDoorstep =
      ValueNotifier<bool>(false);
  dynamic selectedDate, selectedTime;
  String? message;
  Promocode? appliedPromocode;
  double promoCodeDiscount = 0;
  bool isBillDetailsExpanded = true;

  // Billing: same as the service address unless the user picks another saved
  // address (always required for at-store bookings).
  bool _billingSameAsService = true;
  GetAddressModel? _billingAddress;
  late List<Map<String, dynamic>> enabledPaymentMethods = context
      .read<SystemSettingCubit>()
      .getEnabledPaymentMethods(
        isOnlinePaymentAllowed: widget.isFrom != "customJobRequest"
            ? context.read<CartCubit>().isOnlinePaymentAllowed(
                isFrom: widget.isFrom,
              )
            : context.read<SystemSettingCubit>().isOnlinePaymentAllowedGlobally,
        isPayLaterAllowed: widget.isFrom != "customJobRequest"
            ? context.read<CartCubit>().isPayLaterAllowed(isFrom: widget.isFrom)
            : context.read<SystemSettingCubit>().isPayLaterAllowedGlobally,
      );

  ValueNotifier<String> paymentButtonName = ValueNotifier('');

  String? selectedPaymentMethod;
  final TextEditingController _instructionController = TextEditingController();

  final List<Map<String, String>> deliverableOptions = [
    {
      "title": 'atHome',
      "description": 'atHomeDescription',
      "image": AppAssets.homeAdd,
    },
    {
      "title": 'atStore',
      "description": 'atStoreDescription',
      "image": AppAssets.storeOutline,
    },
  ];
  late String selectedDeliverableOption = deliverableOptions[0]['title']!;
  final GlobalKey _deliverablePillKey = GlobalKey();

  late final CheckoutPaymentGateway _paymentGateway = CheckoutPaymentGateway(
    getContext: () => context,
    isMounted: () => mounted,
    getSettings: () => paymentGatewaySetting,
    buildAnalyticsPayload: _buildCartAnalyticsPayload,
    getCurrentTotalAmount: _currentCartTotalAmount,
    onPaymentResult: _navigateToOrderConfirmation,
    isPaymentProcessing: isPaymentProcessing,
  );

  void _onPromoApplied(final Promocode? promocode, final double discount) {
    promoCodeDiscount = discount;
    appliedPromocode = promocode;
    setState(() {});
    _syncPromoToCart();
  }

  void _onPromoRemoved() => _onPromoApplied(null, 0.0);

  void _onPaymentMethodSelected(final String paymentMethod) {
    selectedPaymentMethod = paymentMethod;
    paymentButtonName.value = paymentMethod == "cod"
        ? "bookService"
        : "makePayment";
    setState(() {});
  }

  /// The backend accepted the order: confirm it straight away for cash, or
  /// hand over to the selected payment gateway.
  void _onOrderPlaced(final PlaceOrderSuccess order) {
    placedOrderId = order.orderId;
    final double amount = _computeOnlinePaymentAmount();
    if (selectedPaymentMethod == "cod") {
      _navigateToOrderConfirmation(isSuccess: true);
      return;
    }
    _paymentGateway.startPayment(
      paymentMethod: selectedPaymentMethod,
      amount: amount,
      order: order,
    );
  }

  void _navigateToOrderConfirmation({
    required final bool isSuccess,
    final bool isPending = false,
  }) {
    if (!isSuccess) {
      final payload = _buildCartAnalyticsPayload(
        paymentMethod: selectedPaymentMethod,
        paymentAmount: _currentCartTotalAmount(),
      );
      payload['result'] = isPending ? 'pending' : 'failure';
      ClarityService.logAction(
        isPending
            ? ClarityActions.paymentPending
            : ClarityActions.paymentFailed,
        payload,
      );
      paymentButtonName.value = "rePayment";
      context.read<AddTransactionCubit>().addTransaction(
        status: isPending ? "pending" : "cancelled",
        orderID: placedOrderId ?? "0",
      );
      context.read<BookingCubit>().fetchAllBookings(status: '');
      Navigator.pushNamed(
        context,
        orderConfirmation,
        arguments: {
          'isSuccess': false,
          'isPending': isPending,
          "orderId": placedOrderId,
          "isReBooking": widget.isFrom == "reBooking" ? '1' : '0',
          if (widget.isFrom == "customJobRequest")
            "customJobRequestId": widget.customJobRequestId,
        },
      );
      return;
    }
    final payload = _buildCartAnalyticsPayload(
      paymentMethod: selectedPaymentMethod,
      paymentAmount: _currentCartTotalAmount(),
    );
    payload['result'] = 'success';
    ClarityService.logAction(ClarityActions.paymentSucceeded, payload);
    Navigator.pushNamed(
      context,
      orderConfirmation,
      arguments: {
        'isSuccess': isSuccess,
        "orderId": placedOrderId,
        "isReBooking": widget.isFrom == "reBooking" ? '1' : '0',
        if (widget.isFrom == "customJobRequest")
          "customJobRequestId": widget.customJobRequestId,
      },
    );
  }

  void getPaymentGatewaySetting() {
    paymentGatewaySetting = context
        .read<SystemSettingCubit>()
        .paymentGatewaysSettings;

    if (widget.isFrom != "customJobRequest" &&
        context.read<CartCubit>().isOnlinePaymentAllowed(
          isFrom: widget.isFrom,
        )) {
      paymentButtonName = ValueNotifier("makePayment");
    } else if (widget.isFrom == "customJobRequest" &&
        context.read<SystemSettingCubit>().isOnlinePaymentAllowedGlobally) {
      paymentButtonName = ValueNotifier("makePayment");
    } else {
      paymentButtonName = ValueNotifier("bookService");
    }
  }

  void getMyRequests() {
    if (widget.isFrom == "customJobRequest") {
      final MyRequestCartCubit myRequestCartCubit = context
          .read<MyRequestCartCubit>();
      myRequestCartCubit.emitSuccess(widget.bidder ?? BidProvider.empty());
      _syncSelectedDeliverableOption(
        atStoreAvailable: myRequestCartCubit.checkAtStoreProviderAvailable(
          isFrom: widget.isFrom,
        ),
        atDoorstepAvailable: myRequestCartCubit
            .checkAtDoorstepProviderAvailable(isFrom: widget.isFrom),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    getMyRequests();
    context.read<GetAddressCubit>().fetchAddress();
    getPaymentGatewaySetting();
    _paymentGateway.init();
    if (widget.isFrom != "customJobRequest") {
      final CartCubit cartCubit = context.read<CartCubit>();
      final bool isReorderCart = widget.isFrom == "reBooking";
      final bool cartAlreadyLoaded =
          !isReorderCart &&
          cartCubit.state is CartFetchSuccess &&
          ((cartCubit.state as CartFetchSuccess).cartData.carId?.isNotEmpty ??
              false);

      final bool selectedLocally =
          cartAlreadyLoaded &&
          (widget.isFrom != "cart" ||
              widget.cartId == null ||
              cartCubit.selectPrimaryCart(widget.cartId!));

      if (!selectedLocally) {
        cartCubit.getCartDetails(
          isReorderCart: isReorderCart,
          reOrderId: widget.orderID,
          preferredCartId: widget.isFrom == "cart" ? widget.cartId : null,
        );
      } else if (cartCubit.state is CartFetchSuccess) {
        _syncSelectedDeliverableOption(
          atStoreAvailable: cartCubit.checkAtStoreProviderAvailable(
            isFrom: widget.isFrom,
          ),
          atDoorstepAvailable: cartCubit.checkAtDoorstepProviderAvailable(
            isFrom: widget.isFrom,
          ),
        );
      }
    }
    if (widget.isFrom == "customJobRequest") {
      getMyRequests();
      _refreshCustomJobPricing();
    }
    if (widget.isFrom != "customJobRequest" && widget.providerId != "0") {
      context.read<GetAllPromocodesCubit>().getAllPromocodes(
        providerIdOrSlug: widget.providerId,
      );
    }

    if (widget.isFrom != "customJobRequest" &&
        context.read<CartCubit>().isOnlinePaymentAllowed(
          isFrom: widget.isFrom,
        )) {
      selectedPaymentMethod = enabledPaymentMethods[0]['paymentType'];
    } else if (widget.isFrom == "customJobRequest" &&
        context.read<SystemSettingCubit>().isOnlinePaymentAllowedGlobally) {
      selectedPaymentMethod = enabledPaymentMethods[0]['paymentType'];
    } else {
      selectedPaymentMethod = "cod";
    }

    //listning to the state changes of place order cubit to disable the back button
    context.read<PlaceOrderCubit>().stream.listen((state) {
      isPaymentProcessing.value = state is PlaceOrderInProgress;
    });
  }

  Map<String, Object?> _buildCartAnalyticsPayload({
    String? paymentMethod,
    String? paymentAmount,
  }) {
    final Map<String, Object?> data = {
      'source': widget.isFrom,
      'provider_id': widget.providerId,
      'provider_name': widget.providerName,
      'company_name': widget.companyName,
      'delivery_type': selectedDeliverableOption,
      'selected_date': selectedDate ?? '',
      'selected_time': selectedTime ?? '',
      'custom_job_request_id': widget.customJobRequestId ?? '',
      'payment_method': paymentMethod,
      'payment_amount': paymentAmount,
      'promo_code_name': appliedPromocode?.promoCode ?? '',
    };

    if (widget.isFrom == 'customJobRequest') {
      final myRequestState = context.read<MyRequestCartCubit>().state;
      if (myRequestState is MyRequestCartSuccess) {
        final bidder = myRequestState.bidderData;
        data.addAll({
          'partner_id': bidder.providerId.toString(),
          'partner_name': bidder.translatedProviderName ?? bidder.companyName,
          'bidder_price': bidder.counterPrice,
          'final_total': bidder.finalTotal ?? bidder.counterPrice,
        });
      }
    } else {
      final cartState = context.read<CartCubit>().state;
      if (cartState is CartFetchSuccess) {
        final cart = cartState.cartData;
        final serviceNames =
            cart.cartDetails
                ?.map(
                  (detail) =>
                      detail.serviceDetails?.translatedTitle ??
                      detail.serviceDetails?.title ??
                      '',
                )
                .where((name) => name.isNotEmpty)
                .toList() ??
            <String>[];
        data.addAll({
          'cart_provider_id': cart.providerId ?? '',
          'cart_provider_name':
              cart.translatedProviderName ?? cart.providerName ?? '',
          'services': serviceNames.join('|'),
          'service_count': serviceNames.length,
          'total_quantity': cart.totalQuantity ?? '',
          'subtotal': cart.subTotal ?? '',
          'overall_amount': cart.overallAmount ?? '',
          'promo_code_name':
              cart.appliedPromoCodeName ?? appliedPromocode?.promoCode ?? '',
          'promo_discount': cart.promoCodeDiscountAmount ?? '',
        });
      }
    }

    data.removeWhere(
      (key, value) =>
          value == null ||
          (value is String && value.isEmpty) ||
          (value is num && value == 0),
    );
    return data;
  }

  String _currentCartTotalAmount() {
    final bool isAtStore = selectedDeliverableOption == "atStore";
    if (widget.isFrom == 'customJobRequest') {
      return context.read<MyRequestCartCubit>().getCartTotalAmount(
        isAtStoreBooked: isAtStore,
        isFrom: widget.isFrom,
      );
    }
    return context.read<CartCubit>().getCartTotalAmount(
      isAtStoreBooked: isAtStore,
      isFrom: widget.isFrom,
    );
  }

  void _openProviderInstructionBottomSheet() {
    UiUtils.showBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      useSafeArea: true,
      child: ProviderInstructionBottomSheet(
        initialInstruction: _instructionController.text,
      ),
    ).then((final Object? value) {
      if (value is String) {
        _instructionController.text = value;
      }
    });
  }

  /// `provider_id` for the availability check. The API only wants it for a
  /// plain cart checkout, to pick which of the customer's carts to check —
  /// reorders are resolved from `order_id` and custom requests from
  /// `bidder_id`. The cart flow uses "0" when no single provider is known.
  String? get _availabilityProviderId {
    if (widget.isFrom == "customJobRequest") return null;
    if ((widget.orderID ?? '').isNotEmpty) return null;
    final String id = widget.providerId;
    return id.isEmpty || id == "0" ? null : id;
  }

  void _checkProviderAvailabilityForSelectedAddress() {
    if (selectedAddress == null ||
        selectedDeliverableOption != deliverableOptions[0]["title"]) {
      return;
    }

    final bool isCartDataReady = widget.isFrom == "customJobRequest"
        ? context.read<MyRequestCartCubit>().state is MyRequestCartSuccess
        : context.read<CartCubit>().state is CartFetchSuccess;
    if (!isCartDataReady) return;

    final String key = '${selectedAddress!.id}|$selectedDeliverableOption';
    if (_lastCheckedProviderAvailabilityKey == key) return;
    _lastCheckedProviderAvailabilityKey = key;

    WidgetsBinding.instance.addPostFrameCallback((final _) {
      if (!mounted) return;

      final String latitude = selectedAddress?.lattitude.toString() ?? '';
      final String longitude = selectedAddress?.longitude.toString() ?? '';

      if (context.read<MyRequestCartCubit>().checkAtDoorstepProviderAvailable(
        isFrom: widget.isFrom,
      )) {
        context
            .read<CheckProviderAvailabilityCubit>()
            .checkProviderAvailability(
              customJobRequestId: widget.bidder?.customJobRequestId,
              bidderId: widget.bidder?.providerId.toString(),
              isAuthTokenRequired: true,
              checkingAtCheckOut: '1',
              providerId: _availabilityProviderId,
              addressId: selectedAddress?.id,
              latitude: latitude,
              longitude: longitude,
            );
      } else if (widget.isFrom != "customJobRequest" &&
          context.read<CartCubit>().checkAtDoorstepProviderAvailable(
            isFrom: widget.isFrom,
          )) {
        context
            .read<CheckProviderAvailabilityCubit>()
            .checkProviderAvailability(
              orderId: widget.orderID,
              isAuthTokenRequired: true,
              checkingAtCheckOut: '1',
              providerId: _availabilityProviderId,
              addressId: selectedAddress?.id,
              latitude: latitude,
              longitude: longitude,
            );
      } else {
        // Nothing was checked (the cart said no doorstep service, possibly
        // from before the address was applied). Let the next trigger, such as
        // the cart refresh that follows an address change, try again.
        _lastCheckedProviderAvailabilityKey = null;
      }
    });
  }

  /// Saved addresses finished loading: pre-select the default one.
  void _onAddressesFetched(
    final BuildContext context,
    final List<GetAddressModel> addresses,
  ) {
    for (var i = 0; i < addresses.length; i++) {
      if (addresses[i].isDefault == "1") {
        selectedAddressIndex = i;
        selectedAddress = addresses[i];
        _syncActiveAddress();
        setState(() {});
      }
    }
    context.read<AddressesCubit>().load(addresses);
  }

  /// Falls back to the default (else first) address when none is selected yet,
  /// and makes sure the doorstep coverage check has run for it.
  GetAddressModel _resolveSelectedAddress(
    final List<GetAddressModel> addresses,
  ) {
    if (selectedAddress == null) {
      selectedAddress = addresses.firstWhere(
        (e) => e.isDefault == '1',
        orElse: () => addresses.first,
      );
      _syncActiveAddress();
    }
    _checkProviderAvailabilityForSelectedAddress();
    return selectedAddress!;
  }

  void _onAddressSelected(final GetAddressModel address) {
    selectedAddress = address;
    _syncActiveAddress();
    context.read<CheckProviderAvailabilityCubit>().reset();
    _isLocationUnavailableAtDoorstep.value = false;
    // Picking an address always re-checks coverage,
    // even when it is the one already selected.
    _lastCheckedProviderAvailabilityKey = null;
    _checkProviderAvailabilityForSelectedAddress();
    // Tax and the promo depend on the address; after
    // the availability check, which needs a loaded cart.
    _syncPromoToCart();
    setState(() {});
  }

  void _onDeliverableOptionSelected(final String value) {
    selectedDeliverableOption = value;
    _syncActiveAddress();
    _checkProviderAvailabilityForSelectedAddress();
    setState(() {});
  }

  Widget buildAddMoreAndInstructionPills(final String? providerId) => Row(
    children: [
      if (widget.isFrom == "cart") ...[
        AddMoreItemPill(
          providerId: providerId,
          cartFromProvider: widget.cartFromProvider,
        ),
        const CustomSizedBox(width: 8),
      ],
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _instructionController,
        builder: (context, value, child) => value.text.trim().isNotEmpty
            ? const CustomSizedBox()
            : GestureDetector(
                onTap: _openProviderInstructionBottomSheet,
                child: const WriteInstructionField(),
              ),
      ),
    ],
  );

  void _syncSelectedDeliverableOption({
    required final bool atStoreAvailable,
    required final bool atDoorstepAvailable,
  }) {
    final bool currentSelectionStillValid =
        (selectedDeliverableOption == deliverableOptions[1]['title'] &&
            atStoreAvailable) ||
        (selectedDeliverableOption == deliverableOptions[0]['title'] &&
            atDoorstepAvailable);
    if (!currentSelectionStillValid) {
      selectedDeliverableOption = atDoorstepAvailable
          ? deliverableOptions[0]['title']!
          : deliverableOptions[1]['title']!;
    }
  }

  bool get _isAtStore => selectedDeliverableOption == "atStore";

  /// At-store has no service address to match, so billing is always picked
  /// separately there; doorstep follows the "same as service" tick.
  bool get _isBillingSeparate => _isAtStore || !_billingSameAsService;

  /// Billing address to send. Always sent, at-store or doorstep: the picked
  /// billing address when it differs, otherwise the customer's selected
  /// address (doorstep "same as service").
  GetAddressModel? get _effectiveBillingAddress =>
      _isBillingSeparate ? _billingAddress : selectedAddress;

  /// Doorstep with "same as service location" ticked; at-store billing is
  /// always a separate address.
  bool get _billingSameAsShippingFlag => !_isAtStore && !_isBillingSeparate;

  /// Opens the address form in billing mode (country, region, address custom
  /// fields, mobile) — nothing is saved to the account, the result is only
  /// used for this order.
  void _pickBillingAddress() {
    final GetAddressModel? current = _billingAddress;
    UiUtils.showBottomSheet(
      enableDrag: true,
      isScrollControlled: true,
      useSafeArea: true,
      context: context,
      child: BlocProvider(
        create: (_) => GetCustomFieldsCubit()..fetchCustomFields(),
        child: CustomContainer(
          padding: EdgeInsetsDirectional.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: AddressSheet(
            isBilling: true,
            addressDataModel: AddressModel(
              mobile:
                  current?.mobile ?? '${HiveRepository.getUserMobileNumber}',
              type: current?.type ?? '',
              countryId: current?.countryId,
              regionId: current?.regionId,
            ),
          ),
        ),
      ),
    ).then((final value) {
      if (!mounted || value is! GetAddressModel) return;
      setState(() => _billingAddress = value);
    });
  }

  void placeOrder() {
    if (_isBillingSeparate && _effectiveBillingAddress == null) {
      UiUtils.showMessage(
        context,
        'billingAddressRequired'.translate(context: context),
        ToastificationType.warning,
      );
      return;
    }
    ClarityService.logAction(
      ClarityActions.cartCheckoutTapped,
      _buildCartAnalyticsPayload(
        paymentMethod: selectedPaymentMethod,
        paymentAmount: _currentCartTotalAmount(),
      ),
    );
    context.read<PlaceOrderCubit>().placeOrder(
      status: "awaiting",
      orderId: widget.orderID ?? '',
      customJobRequestId: widget.customJobRequestId ?? '',
      bidderId: widget.providerId,
      // this is partner id which we will get from bidder
      selectedAddressID: selectedAddress?.id,
      promoCodeId: appliedPromocode?.id ?? '',
      paymentMethod: selectedPaymentMethod!,
      orderNote: _instructionController.text.trim().toString(),
      dateOfService: selectedDate!,
      startingTime: selectedTime!,
      isAtStoreOptionSelected: selectedDeliverableOption == "atStore"
          ? "1"
          : "0",
      cartId: context.read<CartCubit>().getCartId(isFrom: widget.isFrom),
      billingAddress: _effectiveBillingAddress,
      billingSameAsShipping: _billingSameAsShippingFlag,
    );
  }

  double _computeOnlinePaymentAmount() => widget.isFrom == 'customJobRequest'
      ? double.parse(
          context.read<MyRequestCartCubit>().getCartTotalAmount(
            isFrom: widget.isFrom,
            isAtStoreBooked: selectedDeliverableOption == "atStore",
          ),
        )
      : double.parse(
              context.read<CartCubit>().getCartTotalAmount(
                isFrom: widget.isFrom,
                isAtStoreBooked: selectedDeliverableOption == "atStore",
              ),
            ) -
            (_cartHasBackendPromo || (_cartPromoError ?? '').isNotEmpty
                ? 0
                : promoCodeDiscount);

  /// Cart calls resolve country/tax from `address_id`, which is only right for
  /// a doorstep booking. At-store the service is at the provider, so a saved
  /// address in another country must not filter the cart (it came back empty
  /// for a cart whose services are in a different country).
  void _syncActiveAddress() {
    CartRepository.activeAddressId = _isAtStore ? null : selectedAddress?.id;
    if (widget.isFrom == "customJobRequest" &&
        (CartRepository.activeAddressId ?? '') != _customJobPricedFor) {
      _refreshCustomJobPricing();
    }
  }

  /// Custom job tax, fees and visiting charge come from get_cart for the
  /// picked address, not from the bid's stored estimate.
  void _refreshCustomJobPricing() {
    final BidProvider? bidder = widget.bidder;
    if (bidder == null) return;
    _customJobPricedFor = CartRepository.activeAddressId ?? '';
    context.read<MyRequestCartCubit>().loadPricing(bidder);
  }

  void _syncPromoToCart() {
    CartRepository.activePromoCodeId = appliedPromocode?.id;
    if (widget.isFrom != 'cart') return;
    // Silent: the promo only reprices the cart, the screen must not reload.
    context.read<CartCubit>().getCartDetails(
      isReorderCart: false,
      preferredCartId: widget.cartId,
      silent: true,
    );
  }

  Cart? get _currentCart {
    final CartState cartState = context.read<CartCubit>().state;
    if (cartState is! CartFetchSuccess) return null;
    return widget.isFrom == 'cart'
        ? cartState.cartData
        : cartState.reOrderCartData;
  }

  bool get _cartHasBackendPromo => _currentCart?.hasBackendPromo ?? false;

  /// Why the backend left the applied promo out of the cart price, if it did.
  String? get _cartPromoError => _currentCart?.promoError;

  @override
  Widget build(final BuildContext context) {
    final bool isCustomJobRequest = widget.isFrom == "customJobRequest";

    return ValueListenableBuilder(
      valueListenable: isPaymentProcessing,
      builder: (context, paymentProcessing, child) {
        return PopScope(
          canPop: !paymentProcessing,
          child: AnnotatedSafeArea(
            isAnnotated: true,
            applyBottomInset: false,
            child: Theme(
              data: Theme.of(context).copyWith(
                bottomSheetTheme: Theme.of(context).bottomSheetTheme.copyWith(
                  constraints: const BoxConstraints(maxWidth: double.infinity),
                ),
              ),
              child: Scaffold(
                backgroundColor: context.colors.backgroundSecondary,
                appBar: UiUtils.getSimpleAppBar(
                  context: context,
                  titleWidget: CheckoutAppBarTitle(
                    isFrom: widget.isFrom,
                    providerName: widget.providerName,
                    companyName: widget.companyName,
                    getCurrentTotalAmount: _currentCartTotalAmount,
                  ),
                  // Pinned stroke under the header; it used to be the top
                  // border of the service location row, which scrolled away.
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(1.5),
                    child: Container(
                      height: 1.5,
                      color: context.colors.borderDefault,
                    ),
                  ),
                  actions: [
                    if (widget.isFrom != 'customJobRequest')
                      CheckoutProviderSwitchAction(
                        isFrom: widget.isFrom,
                        providerId: widget.providerId,
                      ),
                  ],
                  onLeadingTap: paymentProcessing ? () {} : null,
                ),
                body: isCustomJobRequest
                    ? _buildMainScheduleContent(
                        context: context,
                        isCustomJobRequest: isCustomJobRequest,
                      )
                    : BlocConsumer<CartCubit, CartState>(
                        listener: (context, cartState) {
                          if (cartState is CartFetchSuccess) {
                            enabledPaymentMethods = context
                                .read<SystemSettingCubit>()
                                .getEnabledPaymentMethods(
                                  isOnlinePaymentAllowed: context
                                      .read<CartCubit>()
                                      .isOnlinePaymentAllowed(
                                        isFrom: widget.isFrom,
                                      ),
                                  isPayLaterAllowed: context
                                      .read<CartCubit>()
                                      .isPayLaterAllowed(isFrom: widget.isFrom),
                                );
                            _syncSelectedDeliverableOption(
                              atStoreAvailable: context
                                  .read<CartCubit>()
                                  .checkAtStoreProviderAvailable(
                                    isFrom: widget.isFrom,
                                  ),
                              atDoorstepAvailable: context
                                  .read<CartCubit>()
                                  .checkAtDoorstepProviderAvailable(
                                    isFrom: widget.isFrom,
                                  ),
                            );

                            if (enabledPaymentMethods.isNotEmpty) {
                              // Keep the customer's choice across cart refreshes
                              // (e.g. applying a promo) while it is still offered.
                              final bool stillOffered = enabledPaymentMethods
                                  .any(
                                    (final m) =>
                                        m['paymentType'] ==
                                        selectedPaymentMethod,
                                  );
                              if (!stillOffered) {
                                selectedPaymentMethod =
                                    enabledPaymentMethods[0]['paymentType'];
                              }
                            } else {
                              selectedPaymentMethod = "cod";
                            }
                            _checkProviderAvailabilityForSelectedAddress();
                            setState(() {});
                          }
                        },
                        builder: (context, cartState) {
                          if (cartState is CartFetchInProgress) {
                            return Center(
                              child: CustomCircularProgressIndicator(
                                color: context.colors.textBrand,
                              ),
                            );
                          }
                          if (cartState is CartFetchFailure) {
                            return ErrorContainer(
                              errorMessage: cartState.errorMessage,
                              onTapRetry: () {
                                context.read<CartCubit>().getCartDetails(
                                  isReorderCart: widget.isFrom == "reorder",
                                  reOrderId: widget.orderID,
                                );
                              },
                            );
                          }
                          return _buildMainScheduleContent(
                            context: context,
                            isCustomJobRequest: isCustomJobRequest,
                          );
                        },
                      ),
                bottomSheet: ColoredBox(
                  color: context.colors.surfacePrimary,
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    child: ClipShadowBottom(
                      child: CheckoutPayBar(
                        isFrom: widget.isFrom,
                        providerId: widget.providerId,
                        availabilityProviderId: _availabilityProviderId,
                        orderId: widget.orderID,
                        customJobRequestId: widget.customJobRequestId,
                        bidder: widget.bidder,
                        selectedDate: selectedDate,
                        selectedTime: selectedTime,
                        selectedAddress: selectedAddress,
                        isDoorstepSelected:
                            selectedDeliverableOption ==
                            deliverableOptions[0]["title"],
                        selectedPaymentMethod: selectedPaymentMethod,
                        enabledPaymentMethods: enabledPaymentMethods,
                        paymentButtonName: paymentButtonName,
                        isLocationUnavailableAtDoorstep:
                            _isLocationUnavailableAtDoorstep,
                        getOnlinePaymentAmount: _computeOnlinePaymentAmount,
                        onPaymentMethodSelected: _onPaymentMethodSelected,
                        onPlaceOrder: placeOrder,
                        onOrderPlaced: _onOrderPlaced,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _toggleBillDetails() =>
      setState(() => isBillDetailsExpanded = !isBillDetailsExpanded);

  void _onDateTimeSaved(
    final String date,
    final dynamic time,
    final String? newMessage,
  ) {
    if (!mounted) return;
    setState(() {
      selectedDate = date;
      selectedTime = time;
      message = newMessage;
    });
  }

  List<Widget> _buildServicesFooter(final String? providerId) => [
    buildAddMoreAndInstructionPills(providerId),
    ValueListenableBuilder<TextEditingValue>(
      valueListenable: _instructionController,
      builder: (context, value, child) => value.text.trim().isEmpty
          ? const CustomSizedBox()
          : Padding(
              padding: const EdgeInsets.only(top: 12),
              child: FilledInstructionField(
                text: value.text,
                onEdit: _openProviderInstructionBottomSheet,
              ),
            ),
    ),
  ];

  Widget _buildMainScheduleContent({
    required BuildContext context,
    required bool isCustomJobRequest,
  }) {
    final bool isAtStoreProviderAvailable = isCustomJobRequest
        ? context.read<MyRequestCartCubit>().checkAtStoreProviderAvailable(
            isFrom: widget.isFrom,
          )
        : context.read<CartCubit>().checkAtStoreProviderAvailable(
            isFrom: widget.isFrom,
          );

    final bool isAtDoorstepProviderAvailable = isCustomJobRequest
        ? context.read<MyRequestCartCubit>().checkAtDoorstepProviderAvailable(
            isFrom: widget.isFrom,
          )
        : context.read<CartCubit>().checkAtDoorstepProviderAvailable(
            isFrom: widget.isFrom,
          );

    final bool showServiceDeliverableOptions =
        isAtStoreProviderAvailable && isAtDoorstepProviderAvailable;

    final bool showAddressSelector =
        selectedDeliverableOption == deliverableOptions[0]["title"] &&
        isAtDoorstepProviderAvailable;

    // Rebooking reads reOrderCartData, not the user's regular cart.
    final Cart? cartData = isCustomJobRequest ? null : _currentCart;
    final MyRequestCartState myRequestCartState = context
        .read<MyRequestCartCubit>()
        .state;
    final BidProvider? bidderData =
        isCustomJobRequest && myRequestCartState is MyRequestCartSuccess
        ? myRequestCartState.bidderData
        : null;
    final bool isAtStoreSelected =
        selectedDeliverableOption == deliverableOptions[1]["title"];

    final bool hasCartServices =
        cartData == null || (cartData.cartDetails?.isNotEmpty ?? false);

    final GetAllPromocodesState promoState = context
        .watch<GetAllPromocodesCubit>()
        .state;
    final bool hasPromocodesToShow =
        (promoState is GetAllPromocodesFetchSuccess &&
            promoState.promocodeList.isNotEmpty) ||
        appliedPromocode != null;

    return SingleChildScrollView(
      clipBehavior: Clip.none,
      padding: EdgeInsetsDirectional.only(
        bottom:
            kBottomNavigationBarHeight.rh(context) +
            40.rh(context) +
            MediaQuery.viewPaddingOf(context).bottom,
      ),
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (hasCartServices &&
              (showAddressSelector ||
                  showServiceDeliverableOptions ||
                  isAtStoreSelected)) ...[
            CheckoutServiceLocationSection(
              showAddress: showAddressSelector,
              showDeliverableOptions: showServiceDeliverableOptions,
              deliverableOptions: deliverableOptions,
              selectedDeliverableOption: selectedDeliverableOption,
              deliverablePillKey: _deliverablePillKey,
              isAtStore: _isAtStore,
              isBillingSeparate: _isBillingSeparate,
              billingSameAsService: _billingSameAsService,
              billingAddress: _effectiveBillingAddress,
              onAddressesFetched: _onAddressesFetched,
              resolveSelectedAddress: _resolveSelectedAddress,
              onAddressSelected: _onAddressSelected,
              onAddressAdded: () => setState(() {}),
              onDeliverableOptionSelected: _onDeliverableOptionSelected,
              onBillingSameAsServiceChanged: (final bool value) =>
                  setState(() => _billingSameAsService = value),
              onPickBillingAddress: _pickBillingAddress,
              providerAddress: cartData?.providerAddress,
              providerLatitude: cartData?.providerLatitude,
              providerLongitude: cartData?.providerLongitude,
            ),
          ],
          if (isAtStoreSelected &&
              (isCustomJobRequest
                  ? bidderData?.distance != null &&
                        bidderData?.providerLatitude != null &&
                        bidderData?.providerLongitude != null
                  : cartData?.distance != null &&
                        cartData?.providerLatitude != null &&
                        cartData?.providerLongitude != null))
            ProviderDistanceBanner(
              distanceInKm: isCustomJobRequest
                  ? bidderData!.distance!
                  : cartData!.distance!,
              providerAddress: isCustomJobRequest
                  ? (bidderData?.providerAddress ?? '')
                  : (cartData?.providerAddress ?? ''),
              providerLatitude: isCustomJobRequest
                  ? bidderData!.providerLatitude!
                  : cartData!.providerLatitude!,
              providerLongitude: isCustomJobRequest
                  ? bidderData!.providerLongitude!
                  : cartData!.providerLongitude!,
            ),
          if (selectedDeliverableOption == deliverableOptions[0]["title"])
            ValueListenableBuilder<bool>(
              valueListenable: _isLocationUnavailableAtDoorstep,
              builder: (context, isUnavailable, child) => isUnavailable
                  ? ServiceUnavailableBanner(
                      latitude: selectedAddress?.lattitude.toString() ?? '',
                      longitude: selectedAddress?.longitude.toString() ?? '',
                      address: selectedAddress?.address ?? '',
                    )
                  : const CustomSizedBox(),
            ),

          if (!isCustomJobRequest) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: CheckoutServicesCard(
                isFrom: widget.isFrom,
                footerBuilder: _buildServicesFooter,
              ),
            ),
          ],
          if (hasCartServices)
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: 16.rw(context),
                end: 16.rw(context),
                top: !isCustomJobRequest ? 0.rh(context) : 16.rh(context),
              ),
              child: CheckoutDateSelector(
                selectedDate: selectedDate,
                selectedTime: selectedTime,
                message: message,
                isFrom: widget.isFrom,
                providerId: widget.providerId,
                providerAdvanceBookingDays: widget.providerAdvanceBookingDays,
                orderId: widget.orderID,
                customJobRequestId: widget.customJobRequestId,
                onSaved: _onDateTimeSaved,
              ),
            ),
          if (isCustomJobRequest) ...[
            const CustomSizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _instructionController,
                builder: (context, value, child) => value.text.trim().isEmpty
                    ? GestureDetector(
                        onTap: _openProviderInstructionBottomSheet,
                        child: const WriteInstructionField(fullWidth: true),
                      )
                    : CustomContainer(
                        color: context.colors.backgroundPrimary,
                        borderRadius: 12,
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 12,
                        ),
                        child: FilledInstructionField(
                          text: value.text,
                          onEdit: _openProviderInstructionBottomSheet,
                        ),
                      ),
              ),
            ),
          ],
          if (!isCustomJobRequest &&
              hasCartServices &&
              hasPromocodesToShow) ...[
            const CustomSizedBox(height: 16),
            CheckoutPromoSection(
              isFrom: widget.isFrom,
              providerId: widget.providerId,
              isAtStore: _isAtStore,
              appliedPromocode: appliedPromocode,
              onPromoApplied: _onPromoApplied,
              onPromoRemoved: _onPromoRemoved,
            ),
          ],
          const CustomSizedBox(height: 16),
          CheckoutBillSection(
            isFrom: widget.isFrom,
            isAtStore: _isAtStore,
            promoCodeDiscount: promoCodeDiscount,
            isExpanded: isBillDetailsExpanded,
            onToggle: _toggleBillDetails,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _instructionController.dispose();
    paymentButtonName.dispose();
    _isLocationUnavailableAtDoorstep.dispose();
    _cartSubscription?.cancel();
    _paymentGateway.dispose();
    CartRepository.activeAddressId = null;
    CartRepository.activePromoCodeId = null;
    super.dispose();
  }
}

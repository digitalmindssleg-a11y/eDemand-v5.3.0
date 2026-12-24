import 'package:e_demand/app/generalImports.dart';
import 'package:e_demand/cubits/bookingCubits/fetchBookingDetailsCubit.dart';
import 'package:e_demand/ui/screens/bookingsDetails/widgets/bookingActionBar.dart';
import 'package:e_demand/ui/screens/bookingsDetails/widgets/bookingAdditionalPaymentSheet.dart';
import 'package:e_demand/ui/screens/bookingsDetails/widgets/bookingCustomJobRatingCard.dart';
import 'package:e_demand/ui/screens/bookingsDetails/widgets/notesWidget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ignore: must_be_immutable
class BookingDetails extends StatefulWidget {
  BookingDetailModel? bookingDetails;
  final String? bookingId;
  final String? customRequestOrder;

  BookingDetails({
    final Key? key,
    this.bookingDetails,
    this.bookingId,
    this.customRequestOrder,
  }) : assert(
         bookingDetails != null || bookingId != null,
         'Either bookingDetails or bookingId must be provided',
       ),
       super(key: key);

  static Route route(final RouteSettings routeSettings) {
    final Map parameters = routeSettings.arguments as Map;

    final bool hasBookingId =
        parameters.containsKey("bookingId") && parameters["bookingId"] != null;

    return CupertinoPageRoute(
      builder: (final BuildContext context) => Builder(
        builder: (context) {
          return MultiBlocProvider(
            providers: [
              BlocProvider<AddTransactionCubit>(
                create: (context) =>
                    AddTransactionCubit(bookingRepository: BookingRepository()),
              ),
              BlocProvider<ChangeBookingStatusCubit>(
                create: (context) => ChangeBookingStatusCubit(
                  bookingRepository: BookingRepository(),
                ),
              ),
              BlocProvider<FetchBookingDetailsCubit>(
                create: (context) => FetchBookingDetailsCubit(),
              ),
            ],
            child: hasBookingId
                ? BookingDetails(
                    bookingId: parameters["bookingId"],
                    customRequestOrder: parameters["customRequestOrder"],
                  )
                : BookingDetails(bookingDetails: parameters["bookingDetails"]),
          );
        },
      ),
    );
  }

  @override
  State<BookingDetails> createState() => _BookingDetailsState();
}

class _BookingDetailsState extends State<BookingDetails> {
  BookingDetailModel? _bookingDetails;

  late final AdditionalPaymentController _paymentController =
      AdditionalPaymentController(
        getBooking: () => _bookingDetails!,
        getTotalAdditionalCharge: () => _totalAdditionalCharge,
      );

  dynamic selectedDate;
  dynamic selectedTime;
  String? message;

  late final bool _navigatedByBookingId = widget.bookingId != null;

  bool get isPayLaterAllowed => _bookingDetails?.isPayLaterAllowed ?? false;

  bool get isOnlineAllowed =>
      context.read<SystemSettingCubit>().isOnlinePaymentAllowedGlobally;

  bool get isBookingCompleted => _bookingDetails?.status == "completed";

  bool get isBookingCancelled => _bookingDetails?.status == "cancelled";

  bool get isBookingAwaiting => _bookingDetails?.status == "awaiting";

  bool get isOTPSystemEnabled =>
      context.read<SystemSettingCubit>().isOTPSystemEnable;

  // Driven by the backend's own next_status_available list rather than a
  // client-side guess from the raw status string, so the button set always
  // matches what the API actually allows right now.
  bool get isBookingCancelable =>
      _bookingDetails?.nextStatusAvailable?.contains('cancelled') ?? false;

  bool get canReschedule =>
      _bookingDetails?.nextStatusAvailable?.contains('rescheduled') ?? false;

  bool get isCustomJobRequest => _bookingDetails?.isCustomJobRequest ?? false;

  BookingDetailsService? get _customJobService =>
      (_bookingDetails?.services?.isNotEmpty ?? false)
      ? _bookingDetails!.services![0]
      : null;

  bool get _customJobRatingPromptVisible =>
      isCustomJobRequest && isBookingCompleted && _customJobService != null;

  bool get hasAdditionalCharges => _hasAdditionalChargesCondition();

  bool get hasUnpaidAdditionalCharges => _hasUnpaidAdditionalChargesCondition();

  bool get hasRemarks => _bookingDetails?.remarks?.isNotEmpty ?? false;

  bool get isAtStoreBooking => _bookingDetails?.bookingType == 'at_store';

  bool get canTrackOrder =>
      _bookingDetails?.status == "on_the_way" &&
      !isAtStoreBooking &&
      (_bookingDetails?.liveTrackingStarted ?? false);

  String get _totalAdditionalCharge {
    final charges = _bookingDetails?.additionalCharges;
    if (charges == null || charges.isEmpty) return '0';
    final double sum = charges.fold(
      0.0,
      (total, charge) => total + (double.tryParse(charge.charge ?? '0') ?? 0.0),
    );
    return sum.toString();
  }

  bool _hasAdditionalChargesCondition() {
    return _bookingDetails?.additionalCharges != null &&
        _bookingDetails!.additionalCharges!.isNotEmpty &&
        _isValueGreaterThanZero(_totalAdditionalCharge);
  }

  bool _hasUnpaidAdditionalChargesCondition() {
    if (!hasAdditionalCharges) return false;

    final String? paymentStatus =
        _bookingDetails?.additionalChargesPaymentStatus;
    final bool isCod =
        _bookingDetails?.additionalChargesPaymentMethod?.toLowerCase() == 'cod';

    if (paymentStatus == '') return true;
    if (paymentStatus == '2') return true;
    if (paymentStatus == '0') return !isCod;
    return false;
  }

  bool _isValueGreaterThanZero(String? value) {
    if (value == null || value.isEmpty || value == 'null') {
      return false;
    }
    final doubleValue = double.tryParse(value.replaceAll(",", '')) ?? 0.0;
    return doubleValue > 0;
  }

  @override
  void initState() {
    super.initState();
    _bookingDetails = widget.bookingDetails;
    if (widget.bookingId != null && _bookingDetails == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<FetchBookingDetailsCubit>().fetchBookingDetails(
          bookingId: widget.bookingId!,
        );
      });
    } else {
      _initializePaymentMethods();
    }
  }

  void _initializePaymentMethods() {
    _paymentController.enabledPaymentMethods = context
        .read<SystemSettingCubit>()
        .getEnabledPaymentMethods(
          isPayLaterAllowed: isPayLaterAllowed,
          isOnlinePaymentAllowed: isOnlineAllowed,
        );
  }

  @override
  void dispose() {
    _paymentController.dispose();
    super.dispose();
  }

  @override
  Widget build(final BuildContext context) => AnnotatedSafeArea(
    isAnnotated: true,
    applyBottomInset: false,
    child: Scaffold(
      appBar: UiUtils.getSimpleAppBar(
        context: context,
        title: 'bookingDetails'.translate(context: context),
      ),
      body: _buildBody(),
    ),
  );

  Widget _buildBody() {
    return BlocListener<ChangeBookingStatusCubit, ChangeBookingStatusState>(
      listener: (listenerContext, state) {
        _handleBookingStatusChange(
          listenerContext,
          state,
          parentContext: context,
        );
      },
      child: _navigatedByBookingId
          ? _buildFetchBookingDetailsBody()
          : BlocBuilder<BookingCubit, BookingState>(
              builder: (final BuildContext context, final BookingState state) {
                if (state is BookingFetchSuccess) {
                  return _buildBookingDetailsContent();
                }
                return ErrorContainer(
                  errorMessage: 'somethingWentWrong'.translate(
                    context: context,
                  ),
                );
              },
            ),
    );
  }

  Widget _buildFetchBookingDetailsBody() {
    return BlocConsumer<FetchBookingDetailsCubit, FetchBookingDetailsState>(
      listener: (context, state) {
        if (state is FetchBookingDetailsSuccess) {
          _bookingDetails = state.booking;
          _initializePaymentMethods();
        }
      },
      builder: (context, state) {
        if (state is FetchBookingDetailsInProgress) {
          return _buildBookingDetailsShimmer();
        }

        if (state is FetchBookingDetailsFailure) {
          return ErrorContainer(
            errorMessage: state.errorMessage.translate(context: context),
            onTapRetry: () {
              context.read<FetchBookingDetailsCubit>().fetchBookingDetails(
                bookingId: widget.bookingId!,
              );
            },
          );
        }

        if (state is FetchBookingDetailsSuccess) {
          return _buildBookingDetailsContent();
        }

        return _buildBookingDetailsShimmer();
      },
    );
  }

  void _handleBookingStatusChange(
    BuildContext listenerContext,
    state, {
    required BuildContext parentContext,
  }) {
    if (state is ChangeBookingStatusFailure) {
      UiUtils.showMessage(
        context,
        state.errorMessage,
        ToastificationType.error,
      );
    } else if (state is ChangeBookingStatusSuccess) {
      UiUtils.showMessage(context, state.message, ToastificationType.success);
      _bookingDetails = state.bookingData;
      setState(() {});
      try {
        context.read<BookingCubit>().fetchAllBookings();
      } catch (_) {}
    }
  }

  bool get _showFixedActionBar =>
      isBookingCompleted ||
      canReschedule ||
      isBookingCancelable ||
      hasUnpaidAdditionalCharges;

  Widget _buildBookingDetailsContent() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.only(
              top: 16,
              bottom: _showFixedActionBar
                  ? 10
                  : 10 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: _buildCardStackBookingContent(),
          ),
        ),
        if (_showFixedActionBar)
          BookingActionBar(
            booking: _bookingDetails!,
            isBookingCompleted: isBookingCompleted,
            showReorder:
                !isCustomJobRequest && widget.customRequestOrder != '1',
            canReschedule: canReschedule,
            isBookingCancelable: isBookingCancelable,
            hasUnpaidAdditionalCharges: hasUnpaidAdditionalCharges,
            totalAdditionalCharge: _totalAdditionalCharge,
            onReschedule: _handleRescheduleButton,
            onPayAdditionalCharges: _showAdditionalPaymentBottomSheet,
            onCancel: _handleCancelBooking,
          ),
      ],
    );
  }

  Widget _buildCardStackBookingContent() {
    final booking = _bookingDetails!;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookingDetailSummaryCard(
            bookingDetails: booking,
            isOTPSystemEnabled: isOTPSystemEnabled,
            serviceName: isCustomJobRequest ? _customJobService?.title : null,
            serviceCategory: isCustomJobRequest
                ? _customJobService?.categoryName
                : null,
            servicePrice: isCustomJobRequest ? _customJobService?.price : null,
          ),
          const CustomSizedBox(height: 16),
          if (_customJobRatingPromptVisible) ...[
            BookingCustomJobRatingCard(
              booking: booking,
              service: _customJobService!,
              onServiceRated: _onCustomJobServiceRated,
            ),
            const CustomSizedBox(height: 16),
          ],
          if (canTrackOrder) ...[
            _buildTrackOrderMiniMap(),
            const CustomSizedBox(height: 16),
          ],
          if (!isBookingAwaiting) ServiceStatusRow(bookingDetails: booking),

          if (!isCustomJobRequest) ...[
            BookingServicesCard(bookingDetails: booking),
            const CustomSizedBox(height: 16),
          ],
          if (_hasCustomJobProviderNote()) ...[
            NotesWidget(
              title: 'providerMessage',
              notes: _bookingDetails!.customJobRequest!.providerBidNote!,
              isExpandable: true,
            ),
            const CustomSizedBox(height: 16),
          ],
          ServiceTeamCard(bookingDetails: booking),
          if (_hasCustomJobCustomerNote()) ...[
            const CustomSizedBox(height: 16),
            NotesWidget(
              title: 'noteForProvider',
              notes: _bookingDetails!.customJobRequest!.customerJobDescription!,
              isExpandable: true,
            ),
          ],
          if (hasRemarks) ...[
            const CustomSizedBox(height: 16),
            _buildRemarksSection(),
          ],
          if ((booking.workStartedProof?.isNotEmpty ?? false) ||
              (booking.workCompletedProof?.isNotEmpty ?? false)) ...[
            const CustomSizedBox(height: 16),
            ServiceGalleryCard(bookingDetails: booking),
          ],
          const CustomSizedBox(height: 16),
          PriceBreakdownCard(bookingDetails: booking),
        ],
      ),
    );
  }

  Widget _buildTrackOrderMiniMap() {
    return LiveTrackingMiniMapSection(
      orderId: _bookingDetails!.id!,
      addressId: _bookingDetails!.addressId ?? '',
    );
  }

  Widget _buildRemarksSection() {
    return NotesWidget(notes: _bookingDetails!.remarks!);
  }

  Widget _buildBookingDetailsShimmer() => const SingleChildScrollView(
    padding: EdgeInsets.all(10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomShimmerLoadingContainer(
          height: 80,
          borderRadius: UiUtils.borderRadiusOf10,
        ),
        CustomSizedBox(height: 8),
        CustomShimmerLoadingContainer(
          height: 60,
          borderRadius: UiUtils.borderRadiusOf10,
        ),
        CustomSizedBox(height: 8),
        CustomShimmerLoadingContainer(
          height: 120,
          borderRadius: UiUtils.borderRadiusOf10,
        ),
        CustomSizedBox(height: 8),
        CustomShimmerLoadingContainer(
          height: 180,
          borderRadius: UiUtils.borderRadiusOf10,
        ),
        CustomSizedBox(height: 8),
        CustomShimmerLoadingContainer(
          height: 150,
          borderRadius: UiUtils.borderRadiusOf10,
        ),
        CustomSizedBox(height: 8),
        CustomShimmerLoadingContainer(
          height: 100,
          borderRadius: UiUtils.borderRadiusOf10,
        ),
      ],
    ),
  );

  bool _hasCustomJobCustomerNote() {
    final customerNote =
        _bookingDetails?.customJobRequest?.customerJobDescription;
    return customerNote != null && customerNote.isNotEmpty;
  }

  bool _hasCustomJobProviderNote() {
    final providerNote = _bookingDetails?.customJobRequest?.providerBidNote;
    return providerNote != null && providerNote.isNotEmpty;
  }

  void _onCustomJobServiceRated(final BookingDetailsService service) {
    if (!mounted) return;
    setState(() {
      _bookingDetails!.services?[0] = service;
    });
  }

  void _handleRescheduleButton() {
    Navigator.pushNamed(
      context,
      rescheduleServiceRoute,
      arguments: {
        "bookingDetails": _bookingDetails,
        "selectedDate": selectedDate,
        "selectedTime": selectedTime,
      },
    ).then(_handleRescheduleResult);
  }

  void _handleRescheduleResult(dynamic value) {
    if (value == null) return;

    final bool isSaved = value['isSaved'];
    // selectedDate is now returned as String (YYYY-MM-DD format) from calenderBottomSheet
    final dateValue = value['selectedDate'];
    if (dateValue is String) {
      selectedDate = DateTime.parse(dateValue);
    } else if (dateValue is DateTime) {
      selectedDate = dateValue;
    }
    selectedTime = value['selectedTime'];
    message = value['message'];

    if (selectedTime != null && selectedDate != null && isSaved) {
      // Format selectedDate as date only (YYYY-MM-DD) without time
      final formattedDate = DateFormat(
        'yyyy-MM-dd',
      ).format(selectedDate as DateTime);
      context.read<ChangeBookingStatusCubit>().changeBookingStatus(
        pressedButtonName: "reschedule",
        bookingStatus: 'rescheduled',
        bookingId: _bookingDetails!.id!,
        selectedTime: selectedTime.toString(),
        selectedDate: formattedDate,
      );
    }
  }

  void _showAdditionalPaymentBottomSheet() {
    UiUtils.showBottomSheet(
      context: context,
      enableDrag: true,
      child: BookingAdditionalPaymentSheet(controller: _paymentController),
    );
  }

  Future<void> _handleCancelBooking() async {
    final changeStatusCubit = context.read<ChangeBookingStatusCubit>();
    final bookingId = _bookingDetails!.id!;

    int reasonCount = 0;
    try {
      final reasons = await BookingRepository().getCancelReasons();
      reasonCount = reasons.length;
    } catch (_) {}

    if (!mounted) return;

    if (reasonCount == 0) {
      changeStatusCubit.changeBookingStatus(
        pressedButtonName: 'cancelBooking',
        bookingStatus: 'cancelled',
        bookingId: bookingId,
        cancelReasonId: '',
        additionalInfo: null,
      );
      return;
    }

    UiUtils.showBottomSheet(
      enableDrag: true,
      context: context,
      child: BlocProvider<FetchCancelReasonsCubit>(
        create: (_) =>
            FetchCancelReasonsCubit(bookingRepository: BookingRepository()),
        child: BookingCancelReasonBottomSheet(
          onConfirm: (reasonId, _, additionalInfo) {
            changeStatusCubit.changeBookingStatus(
              pressedButtonName: 'cancelBooking',
              bookingStatus: 'cancelled',
              bookingId: bookingId,
              cancelReasonId: reasonId,
              additionalInfo: additionalInfo,
            );
          },
        ),
      ),
    );
  }
}

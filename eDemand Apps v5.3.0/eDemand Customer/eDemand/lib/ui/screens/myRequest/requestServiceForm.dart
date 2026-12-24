import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'widgets/requestAttachment.dart';
import 'widgets/requestAttachmentsCard.dart';
import 'widgets/requestFormCard.dart';

class RequestServiceFormScreen extends StatefulWidget {
  const RequestServiceFormScreen({
    final Key? key,
    this.categoryId,
    this.categoryName,
    this.categoryPath,
  }) : super(key: key);

  final String? categoryId;
  final String? categoryName;
  final List<String>? categoryPath;

  static Route route(final RouteSettings settings) {
    final arguments = settings.arguments as Map?;
    return CupertinoPageRoute(
      builder: (final context) => RequestServiceFormScreen(
        categoryId: arguments?['categoryId'],
        categoryName: arguments?['categoryName'],
        categoryPath: (arguments?['categoryPath'] as List?)?.cast<String>(),
      ),
    );
  }

  @override
  State<RequestServiceFormScreen> createState() =>
      _RequestServiceFormScreenState();
}

class _RequestServiceFormScreenState extends State<RequestServiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController serviceTitleController = TextEditingController();
  TextEditingController serviceDescriptionController = TextEditingController();
  TextEditingController minBudgetController = TextEditingController();
  TextEditingController maxBudgetController = TextEditingController();
  TextEditingController startFromController = TextEditingController();
  TextEditingController endAtController = TextEditingController();
  String selectedStartDate = '';
  String selectedStartTime = '';
  String selectedEndDate = '';
  String selectedEndTime = '';
  String rawStartTime = '';
  String rawEndTime = '';
  String get _currencyPrefixText {
    final String countrySymbol =
        context.read<CountrySettingsCubit>().countrySettings?.currencySymbol ??
        '';
    return '${countrySymbol.isNotEmpty ? countrySymbol : context.read<SystemSettingCubit>().systemCurrency} ';
  }

  String? categoryId;
  String? categoryName;
  final RequestAttachmentsController _attachments =
      RequestAttachmentsController();

  @override
  void initState() {
    categoryId = widget.categoryId;
    categoryName = widget.categoryName;
    super.initState();
  }

  @override
  void dispose() {
    serviceTitleController.dispose();
    serviceDescriptionController.dispose();
    minBudgetController.dispose();
    maxBudgetController.dispose();
    startFromController.dispose();
    endAtController.dispose();
    super.dispose();
  }

  List<String> get _selectedCategoryPath =>
      (widget.categoryPath != null && widget.categoryPath!.isNotEmpty)
      ? widget.categoryPath!
      : [if (categoryName != null) categoryName!];

  @override
  Widget build(final BuildContext context) =>
      AnnotatedRegion<SystemUiOverlayStyle>(
        value: UiUtils.getSystemUiOverlayStyle(context: context),
        child: AnnotatedSafeArea(
          isAnnotated: true,
          applyBottomInset: false,
          child: Scaffold(
            backgroundColor: context.colors.backgroundSecondary,
            appBar: UiUtils.getSimpleAppBar(
              context: context,
              title: 'requestService'.translate(context: context),
              isLeadingIconEnable: true,
              bottom: PreferredSize(
                preferredSize: Size.fromHeight(70.rh(context)),
                child: const RequestServiceStepper(currentStep: 2),
              ),
            ),
            body: Stack(
              children: [
                SingleChildScrollView(
                  padding: EdgeInsetsDirectional.only(
                    bottom:
                        (kBottomNavigationBarHeight + 25).rh(context) +
                        MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSelectedCategoriesCard(),
                          const CustomSizedBox(height: 12),
                          _buildServiceDescriptionCard(),
                          const CustomSizedBox(height: 12),
                          _buildPreferredBudgetCard(),
                          const CustomSizedBox(height: 12),
                          _buildRequestDurationCard(),
                          RequestAttachmentsCard(controller: _attachments),
                        ],
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _buildSubmitBar(),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _buildSubmitBar() => ClipShadowBottom(
    child: CustomContainer(
      width: double.infinity,
      padding: const EdgeInsets.all(
        16,
      ).copyWith(bottom: 16 + MediaQuery.viewPaddingOf(context).bottom),
      color: context.colors.backgroundPrimary,
      boxShadow: [
        BoxShadow(
          color: context.colors.overlayFooterShadow,
          offset: const Offset(0, -2),
          blurRadius: 8,
        ),
      ],
      child: BlocConsumer<MyRequestCubit, MyRequestState>(
        listener: (context, state) {
          if (state is MyRequestSSuccess) {
            context.read<MyRequestListCubit>().fetchRequests();

            Navigator.of(context).pushNamed(
              customJobRequestSuccessScreen,
              arguments: {
                'requestId': state.response['data']?['id']?.toString() ?? '',
              },
            );
          }
        },
        builder: (context, state) {
          return CustomRoundedButton(
            onTap: () {
              if (state is MyRequestLoading) return;
              _submitForm(context);
            },
            buttonTitle: 'submitRequest'.translate(context: context),
            showBorder: false,
            widthPercentage: 1,
            backgroundColor: context.colors.backgroundBrand,
            radius: UiUtils.borderRadiusOf12,
            textSize: 16,
            fontWeight: FontWeight.w500,
            child:
                context.read<MyRequestCubit>().state is MyRequestLoading ||
                    context.read<MyRequestListCubit>().state
                        is MyRequestListInProgress
                ? Center(
                    child: CustomCircularProgressIndicator(
                      color: context.colors.textInverseLight,
                    ),
                  )
                : null,
          );
        },
      ),
    ),
  );

  Widget _buildSelectedCategoriesCard() => RequestFormCard(
    title: 'selectedCategories'.translate(context: context),
    child: Row(
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              for (int i = 0; i < _selectedCategoryPath.length; i++) ...[
                if (i > 0)
                  CustomSvgPicture(
                    svgImage:
                        Directionality.of(context).toString().contains(
                          TextDirection.RTL.value.toLowerCase(),
                        )
                        ? AppAssets.backArrow
                        : AppAssets.backArrowLtr,
                    height: 16,
                    width: 16,
                    color: context.colors.iconPrimary,
                    avoideResponsive: true,
                  ),
                CustomText(
                  _selectedCategoryPath[i],
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: context.colors.textPrimary,
                ),
              ],
            ],
          ),
        ),
        const CustomSizedBox(width: 8),
        CustomInkWellContainer(
          onTap: () => Navigator.pop(context),
          child: CustomContainer(
            padding: const EdgeInsets.all(8),
            color: context.colors.backgroundSecondary,
            borderRadius: 24,
            child: CustomSvgPicture(
              svgImage: AppAssets.edit,
              height: 20,
              width: 20,
              color: context.colors.iconPrimary,
              avoideResponsive: true,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildServiceDescriptionCard() => RequestFormCard(
    title: 'serviceDescription'.translate(context: context),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextFormField(
          controller: serviceTitleController,
          validator: (value) =>
              isTextFieldEmpty(value: value, context: context),
          labelText: 'serviceTitle'.translate(context: context),
          hintText: 'serviceTitle'.translate(context: context),
          isRequired: true,
          fillColor: context.colors.backgroundSecondary,
        ),
        CustomTextFormField(
          validator: (value) =>
              isTextFieldEmpty(value: value, context: context),
          expands: true,
          heightVal: 70,
          textInputType: TextInputType.multiline,
          controller: serviceDescriptionController,
          labelText: 'description'.translate(context: context),
          hintText: 'description'.translate(context: context),
          isRequired: true,
          fillColor: context.colors.backgroundSecondary,
        ),
      ],
    ),
  );

  Widget _buildPreferredBudgetCard() => RequestFormCard(
    title: 'preferredBudget'.translate(context: context),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: CustomTextFormField(
            prefixText: _currencyPrefixText,
            controller: minBudgetController,
            validator: (value) => value!.isEmpty
                ? 'enterMinPrice'.translate(context: context)
                : null,
            textInputType: TextInputType.number,
            allowOnlySingleDecimalPoint: true,
            labelText: 'min'.translate(context: context),
            isRequired: true,
            fillColor: context.colors.backgroundSecondary,
            bottomPadding: 0,
          ),
        ),
        const CustomSizedBox(width: 12),
        Expanded(
          child: CustomTextFormField(
            prefixText: _currencyPrefixText,
            controller: maxBudgetController,
            textInputType: TextInputType.number,
            validator: (value) => value!.isEmpty
                ? 'enterMaxPrice'.translate(context: context)
                : null,
            allowOnlySingleDecimalPoint: true,
            labelText: 'max'.translate(context: context),
            isRequired: true,
            fillColor: context.colors.backgroundSecondary,
            bottomPadding: 0,
          ),
        ),
      ],
    ),
  );

  Widget _buildDateTimeSuffixIcon() => Padding(
    padding: const EdgeInsets.all(12),
    child: CustomSvgPicture(
      svgImage: AppAssets.calendar,
      height: 24,
      width: 24,
      color: context.colors.iconPrimary,
      avoideResponsive: true,
    ),
  );

  Widget _buildRequestDurationCard() => RequestFormCard(
    title: 'requestDuration'.translate(context: context),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextFormField(
          validator: (value) => value!.isEmpty
              ? 'selectStartDateTime'.translate(context: context)
              : null,
          hintText: 'selectStartDateTime'.translate(context: context),
          controller: startFromController,
          callback: () => _selectStartDateTime(context),
          textInputType: TextInputType.datetime,
          isReadOnly: true,
          labelText: 'startAt'.translate(context: context),
          isRequired: true,
          fillColor: context.colors.backgroundSecondary,
          suffixIcon: _buildDateTimeSuffixIcon(),
          bottomPadding: 0,
        ),
        const CustomSizedBox(height: 12),
        CustomTextFormField(
          validator: (value) => value!.isEmpty
              ? 'selectEndDateTime'.translate(context: context)
              : null,
          hintText: 'selectEndDateTime'.translate(context: context),
          controller: endAtController,
          isReadOnly: true,
          callback: () => _selectEndDateTime(context),
          labelText: 'endAt'.translate(context: context),
          isRequired: true,
          fillColor: context.colors.backgroundSecondary,
          suffixIcon: _buildDateTimeSuffixIcon(),
          bottomPadding: 0,
        ),
        const CustomSizedBox(height: 8),
        CustomText(
          'bidWindowHelperText'.translate(context: context),
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: context.colors.textTertiary,
        ),
      ],
    ),
  );

  Future<DateTime?> _pickDateTime({
    required final BuildContext context,
    required final DateTime initialDate,
    required final DateTime firstDate,
    final TimeOfDay? initialTime,
  }) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (final BuildContext context, final Widget? widget) => Theme(
        data: ThemeData(
          colorScheme: Theme.of(context).brightness == Brightness.light
              ? ColorScheme.light(primary: context.colors.backgroundBrand)
              : ColorScheme.dark(primary: context.colors.backgroundBrand),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: context.colors.backgroundSecondary,
            dividerColor: Colors.transparent,
            headerBackgroundColor: context.colors.backgroundSecondary,
            headerForegroundColor: context.colors.textBrand,
          ),
        ),
        child: CustomSizedBox(child: widget),
      ),
    );

    if (!context.mounted || pickedDate == null) return null;

    final currentLocale = StringExtension.getCurrentLocale(context);
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime ?? TimeOfDay.now(),
      builder: (final BuildContext context, final Widget? child) {
        // Override locale to use app's selected language
        return Localizations.override(
          context: context,
          locale: currentLocale,
          child: child,
        );
      },
    );
    if (pickedTime == null) return null;

    return DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
  }

  Future<void> _selectStartDateTime(BuildContext context) async {
    final DateTime? pickedDateTime = await _pickDateTime(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
    );
    if (pickedDateTime == null) return;

    setState(() {
      selectedStartDate =
          '${pickedDateTime.year}-${pickedDateTime.month}-${pickedDateTime.day}';
      selectedStartTime = '${pickedDateTime.hour}:${pickedDateTime.minute}';
      startFromController.text = pickedDateTime.toString().formatDateAndTime();
      rawStartTime = pickedDateTime.toString();
    });
  }

  Future<void> _selectEndDateTime(BuildContext context) async {
    final DateTime startDateTime = DateTime.parse(rawStartTime);
    final DateTime? pickedDateTime = await _pickDateTime(
      context: context,
      initialDate: startDateTime,
      firstDate: startDateTime,
      initialTime: TimeOfDay(
        hour: startDateTime.hour,
        minute: startDateTime.minute,
      ),
    );
    if (pickedDateTime == null) return;

    setState(() {
      selectedEndDate =
          '${pickedDateTime.year}-${pickedDateTime.month}-${pickedDateTime.day}';
      selectedEndTime = '${pickedDateTime.hour}:${pickedDateTime.minute}';
      endAtController.text = pickedDateTime.toString().formatDateAndTime();
      rawEndTime = pickedDateTime.toString();
    });
  }

  Future<void> _submitForm(BuildContext context) async {
    try {
      UiUtils.removeFocus();

      if (_formKey.currentState!.validate()) {
        final bool checkMinMax =
            double.parse(minBudgetController.text) <
                double.parse(maxBudgetController.text) &&
            (maxBudgetController.text.isNotEmpty &&
                maxBudgetController.text.isNotEmpty);

        final DateTime parsedStartTime = DateTime.parse(rawStartTime);
        final DateTime parsedEndTime = DateTime.parse(rawEndTime);

        if (parsedStartTime.isBefore(DateTime.now())) {
          UiUtils.showMessage(
            context,
            'startTimeMustBeFuture'.translate(context: context),
            ToastificationType.warning,
          );
          return;
        }

        final bool checkTime =
            parsedStartTime.isBefore(parsedEndTime) ||
            parsedStartTime.isAtSameMomentAs(parsedEndTime);
        if (!checkTime) {
          UiUtils.showMessage(
            context,
            'invalidTime'.translate(context: context),
            ToastificationType.warning,
          );
          return;
        }
        if (!checkMinMax) {
          UiUtils.showMessage(
            context,
            'minMaxBudgetWarning'.translate(context: context),
            ToastificationType.warning,
          );
          return;
        }
        final Map<String, dynamic> parameters = <String, dynamic>{
          'category_id': categoryId,
          'service_title': serviceTitleController.text,
          'service_short_description': serviceDescriptionController.text,
          'min_price': minBudgetController.text,
          'max_price': maxBudgetController.text,
          'requested_start_date': selectedStartDate,
          'requested_end_date': selectedEndDate,
          'requested_start_time': selectedStartTime,
          'requested_end_time': selectedEndTime,
          'latitude': HiveRepository.getLatitude,
          'longitude': HiveRepository.getLongitude,
        };
        await context.read<MyRequestCubit>().submitCustomJobRequest(
          parameters: parameters,
          filePaths: _attachments.paths,
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      UiUtils.showMessage(context, e.toString(), ToastificationType.error);
    }
  }
}

import 'package:e_demand/app/generalImports.dart';
import 'package:e_demand/ui/widgets/animation/slide_animation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'widgets/providerDetails/providerDetailsAppBar.dart';
import 'widgets/providerDetails/providerDetailsShimmer.dart';
import 'widgets/providerDetails/providerGalleryTab.dart';
import 'widgets/providerDetails/providerMenu.dart';
import 'widgets/providerDetails/providerProfileCard.dart';
import 'widgets/providerDetails/providerQuickFilterRow.dart';

enum ProviderDetailsParamType { slug, id }

class ProviderDetailsScreen extends StatefulWidget {
  const ProviderDetailsScreen({
    required this.providerIDOrSlug,
    final Key? key,
    required this.type,
  }) : super(key: key);
  final String providerIDOrSlug;
  final ProviderDetailsParamType type;

  @override
  State<ProviderDetailsScreen> createState() => _ProviderDetailsScreenState();

  static Route route(final RouteSettings routeSettings) {
    final Map arguments = routeSettings.arguments as Map;
    return CupertinoPageRoute(
      builder: (final context) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => ProviderDetailsAndServiceCubit(
              ServiceRepository(),
              ProviderRepository(),
            ),
          ),
          BlocProvider(
            create: (context) => SearchProviderServicesCubit(
              serviceRepository: ServiceRepository(),
            ),
          ),
        ],
        child: ProviderDetailsScreen(
          providerIDOrSlug: arguments["providerId"],
          type: arguments['type'] ?? ProviderDetailsParamType.id,
        ),
      ),
    );
  }
}

class _ProviderDetailsScreenState extends State<ProviderDetailsScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late TabController _tabController = TabController(length: 4, vsync: this);

  List<String> tabLabels = ['services', 'about', 'gallery', 'review'];

  int selectedIndex = 0;

  String? _selectedCategoryId;
  String? _selectedCategoryName;
  ServiceFilterModel? _serviceFilter;

  ScrollController _serviceListScrollController = ScrollController();

  bool _showBackToTop = false;

  double? calculatedWidth;

  final GlobalKey _providerMenuButtonKey = GlobalKey();
  final GlobalKey _profileCardKey = GlobalKey();
  double? _measuredCardHeight;

  void _measureProfileCardHeight() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final double? renderedHeight =
          _profileCardKey.currentContext?.size?.height;
      if (renderedHeight != null &&
          renderedHeight != _measuredCardHeight &&
          renderedHeight > 0) {
        setState(() => _measuredCardHeight = renderedHeight);
      }
    });
  }

  late final bool isTablet = ResponsiveHelper.isTablet(context);

  @override
  void initState() {
    super.initState();

    fetchProviderDetailsAndServices();

    _tabController.addListener(() {
      if (_tabController.indexIsChanging ||
          _tabController.index != selectedIndex) {
        setState(() {
          selectedIndex = _tabController.index;
        });
      }
    });

    _serviceListScrollController.addListener(_handleBackToTopVisibility);
  }

  void _handleBackToTopVisibility() {
    final bool shouldShow =
        _serviceListScrollController.hasClients &&
        _serviceListScrollController.offset > 300;
    if (shouldShow != _showBackToTop) {
      setState(() => _showBackToTop = shouldShow);
    }
  }

  void _scrollBackToTop() {
    _serviceListScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  void serviceListScrollController() {
    if (mounted &&
        !context.read<ProviderDetailsAndServiceCubit>().hasMoreServices()) {
      return;
    }
    // nextPageTrigger will have a value equivalent to 70% of the list size.
    final nextPageTrigger =
        0.7 * _serviceListScrollController.position.maxScrollExtent;

    // _scrollController fetches the next paginated data when the current position of the user on the screen has surpassed
    if (_serviceListScrollController.position.pixels > nextPageTrigger) {
      if (mounted) {
        context.read<ProviderDetailsAndServiceCubit>().fetchMoreServices(
          providerId: widget.providerIDOrSlug,
          type: widget.type,
        );
      }
    }
  }

  void fetchProviderDetailsAndServices() {
    context
        .read<ProviderDetailsAndServiceCubit>()
        .fetchProviderDetailsAndServices(
          providerId: widget.providerIDOrSlug,
          type: widget.type,
        );
    context.read<ReviewCubit>().fetchReview(
      providerId: widget.providerIDOrSlug,
      type: widget.type,
    );
    context.read<GetAllPromocodesCubit>().getAllPromocodes(
      providerIdOrSlug: widget.providerIDOrSlug,
      type: widget.type,
    );
  }

  Widget _profileCard(
    ProviderDetailsAndServiceFetchSuccess state,
    List<Promocode> promocodeList,
  ) {
    _measureProfileCardHeight();
    return ProviderProfileCard(
      state: state,
      promocodeList: promocodeList,
      cardKey: _profileCardKey,
      cardWidth: calculatedWidth,
    );
  }

  Future<void> _showCategoriesBottomSheet() async {
    final ProviderDetailsAndServiceState cubitState = context
        .read<ProviderDetailsAndServiceCubit>()
        .state;
    if (cubitState is! ProviderDetailsAndServiceFetchSuccess) {
      return;
    }

    final Object? result = await UiUtils.showBottomSheet(
      context: context,
      enableDrag: true,
      isScrollControlled: true,
      useSafeArea: true,
      child: CategoriesBottomSheet(
        providerId: cubitState.providerDetails.providerId ?? '',
      ),
    );

    if (result is AllCategoryModel && mounted) {
      setState(() {
        _selectedCategoryId = result.id;
        _selectedCategoryName = result.translated_name;
      });
      context.read<ProviderDetailsAndServiceCubit>().fetchFilteredServices(
        providerId: widget.providerIDOrSlug,
        type: widget.type,
        filter: _serviceFilter,
        categoryId: result.id,
      );
    }
  }

  void _clearCategoryFilter() {
    setState(() {
      _selectedCategoryId = null;
      _selectedCategoryName = null;
    });
    context.read<ProviderDetailsAndServiceCubit>().fetchFilteredServices(
      providerId: widget.providerIDOrSlug,
      type: widget.type,
      filter: _serviceFilter,
      categoryId: '',
    );
  }

  Future<void> _showFilterBottomSheet() async {
    final ProviderDetailsAndServiceState cubitState = context
        .read<ProviderDetailsAndServiceCubit>()
        .state;
    final double maxPrice = cubitState is ProviderDetailsAndServiceFetchSuccess
        ? (cubitState.serviceMaxPrice ?? 2000.0)
        : 2000.0;
    final double minPrice = cubitState is ProviderDetailsAndServiceFetchSuccess
        ? (cubitState.serviceMinPrice ?? 0.0)
        : 0.0;

    final Object? result = await UiUtils.showBottomSheet(
      context: context,
      enableDrag: true,
      isScrollControlled: true,
      useSafeArea: true,
      child: FilterBottomSheet(
        maxPrice: maxPrice,
        minPrice: minPrice,
        currentFilter: _serviceFilter,
      ),
    );

    if (result is ServiceFilterModel && mounted) {
      final ServiceFilterModel? newFilter = result.isEmpty ? null : result;
      setState(() {
        _serviceFilter = newFilter;
      });
      context.read<ProviderDetailsAndServiceCubit>().fetchFilteredServices(
        providerId: widget.providerIDOrSlug,
        type: widget.type,
        filter: newFilter,
        categoryId: _selectedCategoryId,
      );
    }
  }

  void _clearServiceFilter() {
    setState(() {
      _serviceFilter = null;
    });
    context.read<ProviderDetailsAndServiceCubit>().fetchFilteredServices(
      providerId: widget.providerIDOrSlug,
      type: widget.type,
      filter: null,
      categoryId: _selectedCategoryId,
    );
  }

  /// Stores [filter] and refetches the services with the selected category.
  void _applyServiceFilter(final ServiceFilterModel? filter) {
    setState(() {
      _serviceFilter = filter;
    });
    context.read<ProviderDetailsAndServiceCubit>().fetchFilteredServices(
      providerId: widget.providerIDOrSlug,
      type: widget.type,
      filter: filter,
      categoryId: _selectedCategoryId,
    );
  }

  Widget _categoriesButton(BuildContext context) {
    return CustomInkWellContainer(
      onTap: _showCategoriesBottomSheet,
      child: Container(
        padding: const EdgeInsetsDirectional.only(
          top: 12,
          bottom: 12,
          start: 12,
          end: 16,
        ),
        decoration: BoxDecoration(
          color: context.colors.backgroundInverse,
          borderRadius: BorderRadius.circular(UiUtils.borderRadiusOf12),
          boxShadow: [
            BoxShadow(
              color: context.colors.overlayFooterShadow,
              blurRadius: 32,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            CustomSvgPicture(
              avoideResponsive: true,
              svgImage: AppAssets.squaresFour,
              height: 24,
              width: 24,
              color: context.colors.iconInverse,
            ),
            CustomText(
              'categories'.translate(context: context),
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: context.colors.textInverseDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _backToTopButton(BuildContext context) {
    return CustomInkWellContainer(
      onTap: _scrollBackToTop,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsetsDirectional.all(8),
        decoration: BoxDecoration(
          color: context.colors.backgroundInverse,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: context.colors.overlayFooterShadow,
              blurRadius: 8,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Icon(
              Icons.arrow_upward,
              color: context.colors.iconInverse,
              size: 16,
            ),
            // CustomSvgPicture(
            //   avoideResponsive: true,
            //   svgImage: AppAssets.upArrow,
            //   height: 16,
            //   width: 16,
            //   color: context.colors.iconInverse,
            // ),
            CustomText(
              'backToTop'.translate(context: context),
              fontSize: 12,
              color: context.colors.textInverseDark,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _serviceListScrollController.removeListener(_handleBackToTopVisibility);
    _serviceListScrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(final BuildContext context) {
    calculatedWidth = context.screenWidth - 16;

    super.build(context);
    return AnnotatedSafeArea(
      isAnnotated: true,
      applyBottomInset: false,
      child: Scaffold(
        bottomNavigationBar: const BannerAdWidget(applyBottomInset: true),
        body: UiUtils.restoreBottomInset(
          inset: MediaQuery.viewPaddingOf(context).bottom,
          child: BlocBuilder<SystemSettingCubit, SystemSettingState>(
            builder: (context, SystemSettingState systemSettingState) {
              if (systemSettingState is! SystemSettingFetchSuccess) {
                return ProviderDetailsShimmer(tabCount: tabLabels.length);
              }
              return BlocBuilder<CartCubit, CartState>(
                builder: (final BuildContext context, final CartState state) =>
                    BlocConsumer<
                      ProviderDetailsAndServiceCubit,
                      ProviderDetailsAndServiceState
                    >(
                      listener: (final context, final state) {
                        if (state is ProviderDetailsAndServiceFetchSuccess &&
                            state.providerDetails.isBookmark == '1' &&
                            !context.read<BookmarkCubit>().isPartnerBookmark(
                              state.providerDetails.providerId ?? '',
                            )) {
                          context.read<BookmarkCubit>().addBookmark(
                            state.providerDetails,
                          );
                        }
                      },
                      builder: (final context, final state) {
                        if (state is ProviderDetailsAndServiceFetchFailure) {
                          return Center(
                            child: ErrorContainer(
                              showRetryButton: true,
                              onTapRetry: () {
                                fetchProviderDetailsAndServices();
                              },
                              errorMessage: state.errorMessage.translate(
                                context: context,
                              ),
                            ),
                          );
                        } else if (state
                            is ProviderDetailsAndServiceFetchSuccess) {
                          final double appbarimageContainerHight =
                              context.screenHeight.rh(context) * 0.27;
                          final double providerContainerHight = 200.rh(context);
                          final GetAllPromocodesState promocodeState = context
                              .watch<GetAllPromocodesCubit>()
                              .state;
                          final List<Promocode> promocodeList =
                              promocodeState is GetAllPromocodesFetchSuccess
                              ? promocodeState.promocodeList
                              : <Promocode>[];
                          final double promocodeHight =
                              promocodeList.length == 1
                              ? 100.rh(context)
                              : promocodeList.isNotEmpty
                              ? 120.rh(context)
                              : 10.rh(context);
                          final bool hasPromoCode = promocodeList.isNotEmpty;
                          final double scrollThreshold = hasPromoCode
                              ? 250.rs(context)
                              : 150.rs(context);
                          final double cardTotalHeight =
                              _measuredCardHeight ??
                              (hasPromoCode
                                  ? providerContainerHight +
                                        24.rh(context) +
                                        promocodeHight
                                  : providerContainerHight);
                          final double cardOverlapAmount = 45.rh(context);

                          final CartState cartState = context
                              .watch<CartCubit>()
                              .state;
                          final bool showsAddToCartBar =
                              cartState is CartFetchSuccess &&
                              cartState.cartData.providerId ==
                                  widget.providerIDOrSlug;
                          final bool showsOtherProviderCartBar =
                              cartState is CartFetchSuccess &&
                              (cartState.cartData.cartDetails ?? [])
                                  .isNotEmpty &&
                              cartState.cartData.providerId !=
                                  widget.providerIDOrSlug;
                          const double cartBarHeight =
                              kBottomNavigationBarHeight * 1.3;

                          return Stack(
                            children: [
                              NestedScrollView(
                                physics: const ClampingScrollPhysics(),
                                controller: _serviceListScrollController,
                                headerSliverBuilder:
                                    (
                                      final BuildContext context,
                                      final bool innerBoxIsScrolled,
                                    ) => <Widget>[
                                      ProviderDetailsAppBar(
                                        state: state,
                                        type: widget.type,
                                        tabController: _tabController,
                                        tabLabels: tabLabels,
                                        selectedIndex: selectedIndex,
                                        isTablet: isTablet,
                                        scrollThreshold: scrollThreshold,
                                        bannerHeight: appbarimageContainerHight,
                                        cardTotalHeight: cardTotalHeight,
                                        cardOverlapAmount: cardOverlapAmount,
                                        menuButtonKey: _providerMenuButtonKey,
                                        onMenuTap: () => showProviderMenu(
                                          context: context,
                                          buttonKey: _providerMenuButtonKey,
                                          providerDetails:
                                              state.providerDetails,
                                          onShare: () =>
                                              _handleShareButtonClick(
                                                providerDetails:
                                                    state.providerDetails,
                                              ),
                                        ),
                                        profileCardBuilder: () =>
                                            _profileCard(state, promocodeList),
                                        quickFilterRow: ProviderQuickFilterRow(
                                          filter: _serviceFilter,
                                          onFilterChanged: _applyServiceFilter,
                                          onOpenFilterSheet:
                                              _showFilterBottomSheet,
                                        ),
                                      ),
                                    ],
                                body: TabBarView(
                                  controller: _tabController,
                                  physics: const BouncingScrollPhysics(),
                                  children: [
                                    ProviderServicesContainer(
                                      isProviderAvailableAtLocation:
                                          state
                                              .providerDetails
                                              .isAvailableAtLocation ??
                                          '1',
                                      providerID:
                                          state.providerDetails.providerId ??
                                          "0",
                                      selectedCategoryId: _selectedCategoryId,
                                      selectedCategoryName:
                                          _selectedCategoryName,
                                      onClearCategoryFilter:
                                          _clearCategoryFilter,
                                      filter: _serviceFilter,
                                      onClearFilter: _clearServiceFilter,
                                    ),
                                    SlideAnimationScope(
                                      builder: (context, controller) =>
                                          SlideAnimation(
                                            position: 0,
                                            itemCount: 1,
                                            slideDirection:
                                                SlideDirection.fromBottom,
                                            animationController: controller,
                                            child: AboutProviderContainer(
                                              providerDetails:
                                                  state.providerDetails,
                                            ),
                                          ),
                                    ),
                                    SlideAnimationScope(
                                      builder: (context, controller) =>
                                          SlideAnimation(
                                            position: 0,
                                            itemCount: 1,
                                            slideDirection:
                                                SlideDirection.fromBottom,
                                            animationController: controller,
                                            child: ProviderGalleryTab(
                                              images:
                                                  state
                                                      .providerDetails
                                                      .otherImagesOfTheService ??
                                                  [],
                                            ),
                                          ),
                                    ),
                                    SlideAnimationScope(
                                      builder: (context, controller) =>
                                          SlideAnimation(
                                            position: 0,
                                            itemCount: 1,
                                            slideDirection:
                                                SlideDirection.fromBottom,
                                            animationController: controller,
                                            child: ReviewContent(
                                              providerDetails:
                                                  state.providerDetails,
                                              bottomInset:
                                                  MediaQuery.viewPaddingOf(
                                                    context,
                                                  ).bottom,
                                            ),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              if (showsAddToCartBar)
                                PositionedDirectional(
                                  start: 0,
                                  end: 0,
                                  bottom: MediaQuery.viewPaddingOf(
                                    context,
                                  ).bottom,
                                  child: const AddToCartContainer(),
                                ),
                              if (showsOtherProviderCartBar)
                                PositionedDirectional(
                                  start: 0,
                                  end: 0,
                                  bottom: 0,
                                  child: CartSubDetailsContainer(
                                    providerID:
                                        state.providerDetails.providerId,
                                  ),
                                ),
                              if (selectedIndex == 0)
                                PositionedDirectional(
                                  start: 0,
                                  end: 0,
                                  bottom:
                                      MediaQuery.viewPaddingOf(context).bottom +
                                      16.rh(context) +
                                      ((showsAddToCartBar ||
                                              showsOtherProviderCartBar)
                                          ? cartBarHeight
                                          : 0),
                                  child: Center(
                                    child: _categoriesButton(context),
                                  ),
                                ),
                              if (_showBackToTop && selectedIndex == 0)
                                PositionedDirectional(
                                  start: 0,
                                  end: 0,
                                  top:
                                      MediaQuery.paddingOf(context).top +
                                      kToolbarHeight +
                                      48.rh(context) +
                                      48.rh(context) +
                                      8.rh(context),
                                  child: Center(
                                    child: _backToTopButton(context),
                                  ),
                                ),
                            ],
                          );
                        }
                        return ProviderDetailsShimmer(
                          tabCount: tabLabels.length,
                        );
                      },
                    ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;

  //to prevent multi-taps
  bool isSharing = false;

  Future<void> _handleShareButtonClick({
    required Providers providerDetails,
  }) async {
    if (isSharing) {
      return;
    }
    isSharing = true;
    ClarityService.logAction(ClarityActions.serviceDetailShareTapped, {
      'provider_id': providerDetails.id ?? '',
      'provider_name':
          providerDetails.translatedCompanyName ??
          providerDetails.companyName ??
          '',
    });
    final String shareURL =
        '$deepLinkDomain/provider-details/${providerDetails.slug}?lang=${HiveRepository.getCurrentLanguage()!.languageCode}&lat=${HiveRepository.getLatitude}&lng=${HiveRepository.getLongitude}&share=true';
    await UiUtils.share(context: context, shareURL, subject: "Share Provider");
    isSharing = false;
  }
}

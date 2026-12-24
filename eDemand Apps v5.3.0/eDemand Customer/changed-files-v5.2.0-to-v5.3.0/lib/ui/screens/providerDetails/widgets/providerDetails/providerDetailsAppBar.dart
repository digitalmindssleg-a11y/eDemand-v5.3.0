import 'package:e_demand/app/generalImports.dart';
import 'package:e_demand/ui/widgets/animation/slide_animation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ProviderDetailsAppBar extends StatelessWidget {
  const ProviderDetailsAppBar({
    required this.state,
    required this.type,
    required this.tabController,
    required this.tabLabels,
    required this.selectedIndex,
    required this.scrollThreshold,
    required this.isTablet,
    required this.bannerHeight,
    required this.cardTotalHeight,
    required this.cardOverlapAmount,
    required this.menuButtonKey,
    required this.onMenuTap,
    required this.profileCardBuilder,
    required this.quickFilterRow,
    super.key,
  });

  final ProviderDetailsAndServiceFetchSuccess state;
  final ProviderDetailsParamType type;
  final TabController tabController;
  final List<String> tabLabels;
  final int selectedIndex;
  final bool isTablet;

  /// Scroll offset after which the app bar shows the provider name.
  final double scrollThreshold;
  final double bannerHeight;
  final double cardTotalHeight;
  final double cardOverlapAmount;

  /// Key on the menu button so the popup menu can anchor to it.
  final GlobalKey menuButtonKey;
  final VoidCallback onMenuTap;

  /// Built lazily inside the sliver so it re-measures on every layout.
  final Widget Function() profileCardBuilder;
  final Widget quickFilterRow;

  Widget _circleButton(
    final BuildContext context, {
    required final String icon,
    required final VoidCallback onTap,
    final Key? key,
  }) {
    return CustomInkWellContainer(
      key: key,
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: context.colors.backgroundPrimary,
          shape: BoxShape.circle,
        ),
        child: CustomSvgPicture(
          svgImage: icon,
          color: context.colors.textPrimary,
          height: 24,
          width: 24,
        ),
      ),
    );
  }

  Widget _banner(final BuildContext context) {
    return CustomSizedBox(
      height: bannerHeight + (cardTotalHeight - cardOverlapAmount),
      width: double.maxFinite,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: context.screenWidth,
            height: bannerHeight,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(
                  width: 1.5,
                  color: context.colors.borderMuted,
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              child: CustomCachedNetworkImage(
                networkImageUrl: state.providerDetails.bannerImage!,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Align(alignment: Alignment.bottomCenter, child: profileCardBuilder()),
        ],
      ),
    );
  }

  @override
  Widget build(final BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final bool isCollapsed = constraints.scrollOffset >= scrollThreshold;
        return SliverAppBar(
          title: isCollapsed
              ? CustomText(
                  state.providerDetails.translatedCompanyName!,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: context.colors.textPrimary,
                )
              : const SizedBox.shrink(),
          leading: Padding(
            padding: const EdgeInsetsDirectional.all(10),
            child: _circleButton(
              context,
              icon:
                  Directionality.of(
                    context,
                  ).toString().contains(TextDirection.RTL.value.toLowerCase())
                  ? AppAssets.rightArrow
                  : AppAssets.leftArrow,
              onTap: () {
                Navigator.pop(context);
              },
            ),
          ),
          bottom: PreferredSize(
            preferredSize: Size(
              double.infinity,
              48.rh(context) + (selectedIndex == 0 ? 48.rh(context) : 0),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: context.colors.backgroundPrimary,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SlideAnimationScope(
                    builder: (context, controller) => SlideAnimation(
                      position: 0,
                      itemCount: 1,
                      slideDirection: SlideDirection.fromBottom,
                      animationController: controller,
                      child: TopRoundedUnderlineTabBar(
                        border: Border(
                          bottom: BorderSide(
                            color: context.colors.borderMuted,
                            width: 1.5,
                          ),
                        ),
                        controller: tabController,
                        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                        tabs: tabLabels
                            .map((e) => Text(e.translate(context: context)))
                            .toList(),
                      ),
                    ),
                  ),
                  if (selectedIndex == 0) quickFilterRow,
                ],
              ),
            ),
          ),
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
          ),
          pinned: true,
          elevation: 0,
          surfaceTintColor: context.colors.backgroundPrimary,
          expandedHeight:
              bannerHeight +
              (cardTotalHeight - cardOverlapAmount) +
              // Card -> tabs gap (+ room for the filter
              // row on the services tab). Tablet uses
              // unscaled values that land the tabs ~8
              // below the card, matching the 8 between
              // tabs and services.
              (isTablet
                  ? (selectedIndex == 0 ? 82 : 24)
                  : 28.rh(context) + (selectedIndex == 0 ? 48.rh(context) : 0)),
          backgroundColor: isCollapsed
              ? context.colors.backgroundPrimary
              : context.colors.backgroundSecondary,
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                end: 16,
                top: 10,
                bottom: 10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _circleButton(
                    context,
                    icon: AppAssets.search,
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        providerServiceSearchScreen,
                        arguments: {
                          'providerId': state.providerDetails.providerId ?? '0',
                          'type': type,
                          'isProviderAvailableAtLocation':
                              state.providerDetails.isAvailableAtLocation ??
                              '1',
                          'searchCubit': context
                              .read<SearchProviderServicesCubit>(),
                        },
                      );
                    },
                  ),
                  const CustomSizedBox(width: 12),
                  _circleButton(
                    context,
                    key: menuButtonKey,
                    icon: AppAssets.menu,
                    onTap: onMenuTap,
                  ),
                ],
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.pin,
            stretchModes: const [StretchMode.zoomBackground],
            background: Column(
              mainAxisSize: MainAxisSize.min,
              children: [_banner(context)],
            ),
          ),
        );
      },
    );
  }
}

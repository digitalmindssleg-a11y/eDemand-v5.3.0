import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

class ProviderQuickFilterRow extends StatelessWidget {
  const ProviderQuickFilterRow({
    required this.filter,
    required this.onFilterChanged,
    required this.onOpenFilterSheet,
    super.key,
  });

  final ServiceFilterModel? filter;
  final ValueChanged<ServiceFilterModel?> onFilterChanged;
  final VoidCallback onOpenFilterSheet;

  void _toggleTopRated(final bool isTopRated) {
    final ServiceFilterModel? updatedFilter;
    if (isTopRated) {
      final cleared = filter?.copyWith(clearSort: true);
      updatedFilter = (cleared != null && !cleared.isEmpty) ? cleared : null;
    } else {
      updatedFilter = (filter ?? const ServiceFilterModel()).copyWith(
        sortBy: ServiceSortBy.topRated,
      );
    }
    onFilterChanged(updatedFilter);
  }

  void _toggleServiceMode(final ServiceModeFilter mode) {
    final bool isActive = filter?.serviceMode == mode;
    final ServiceFilterModel? updatedFilter;
    if (isActive) {
      final cleared = filter?.copyWith(clearServiceMode: true);
      updatedFilter = (cleared != null && !cleared.isEmpty) ? cleared : null;
    } else {
      updatedFilter = (filter ?? const ServiceFilterModel()).copyWith(
        serviceMode: mode,
      );
    }
    onFilterChanged(updatedFilter);
  }

  void _togglePayLater(final bool isPayLater) {
    final ServiceFilterModel? updatedFilter;
    if (isPayLater) {
      final toggled = (filter ?? const ServiceFilterModel()).copyWith(
        payLaterAllowed: false,
      );
      updatedFilter = toggled.isEmpty ? null : toggled;
    } else {
      updatedFilter = (filter ?? const ServiceFilterModel()).copyWith(
        payLaterAllowed: true,
      );
    }
    onFilterChanged(updatedFilter);
  }

  Widget _chip(
    final BuildContext context, {
    required final String label,
    String? icon,
    VoidCallback? onTap,
    bool isSelected = false,
  }) {
    return CustomInkWellContainer(
      borderRadius: BorderRadius.circular(UiUtils.borderRadiusOf12),
      onTap: onTap,
      child: CustomContainer(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: isSelected
            ? context.colors.backgroundBrandSubtle
            : context.colors.backgroundSecondary,
        borderRadius: UiUtils.borderRadiusOf12,
        border: isSelected
            ? Border.all(color: context.colors.backgroundBrand, width: 1)
            : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              CustomSvgPicture(
                avoideResponsive: true,
                svgImage: icon,
                height: 20,
                width: 20,
                color: isSelected
                    ? context.colors.textBrand
                    : context.colors.textPrimary,
              ),
              const CustomSizedBox(width: 8),
            ],
            CustomText(
              label,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
              color: isSelected
                  ? context.colors.textBrand
                  : context.colors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(final BuildContext context) {
    final bool isFilterActive = filter != null && !filter!.isEmpty;
    final bool isTopRated = filter?.sortBy == ServiceSortBy.topRated;
    final bool isDoorstep = filter?.serviceMode == ServiceModeFilter.atDoorstep;
    final bool isPayLater = filter?.payLaterAllowed ?? false;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.colors.backgroundPrimary,
        boxShadow: [
          BoxShadow(
            color: context.colors.overlayHeaderShadow,
            blurRadius: 16,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _chip(
              context,
              icon: AppAssets.sortFilter,
              label: 'filter'.translate(context: context),
              isSelected: isFilterActive,
              onTap: onOpenFilterSheet,
            ),
            const CustomSizedBox(width: 8),
            _chip(
              context,
              label: 'topRated'.translate(context: context),
              isSelected: isTopRated,
              onTap: () => _toggleTopRated(isTopRated),
            ),
            const CustomSizedBox(width: 8),
            _chip(
              context,
              label: 'doorstep'.translate(context: context),
              isSelected: isDoorstep,
              onTap: () => _toggleServiceMode(ServiceModeFilter.atDoorstep),
            ),
            const CustomSizedBox(width: 8),
            _chip(
              context,
              label: 'payLater'.translate(context: context),
              isSelected: isPayLater,
              onTap: () => _togglePayLater(isPayLater),
            ),
          ],
        ),
      ),
    );
  }
}

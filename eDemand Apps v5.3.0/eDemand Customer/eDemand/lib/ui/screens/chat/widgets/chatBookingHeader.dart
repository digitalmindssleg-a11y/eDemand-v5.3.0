import 'package:e_demand/app/generalImports.dart';
import 'package:flutter/material.dart';

class ChatBookingHeader extends StatelessWidget {
  const ChatBookingHeader({super.key, required this.chatUser});

  final ChatUser chatUser;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatMessagesCubit, ChatMessagesState>(
      builder: (context, state) {
        if (state is! ChatMessagesFetchSuccess) {
          return const SizedBox.shrink();
        }
        final ChatParticipant? handyman = state.handyman;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.bookingServices.isNotEmpty)
              _buildBookingCard(
                context,
                services: state.bookingServices,
                startDate: state.bookingStartDate,
                startTime: state.bookingStartTime,
                status: state.bookingStatus,
              ),
            if (handyman != null) _buildHandymanBanner(context, handyman),
          ],
        );
      },
    );
  }

  Widget _buildBookingCard(
    BuildContext context, {
    required List<ChatParticipant> services,
    required String startDate,
    required String startTime,
    required String status,
  }) {
    final String firstServiceName = services.first.name;
    final int moreCount = services.length - 1;

    final String formattedDate = startDate.formatDate();
    final String formattedTime = startTime.localeFormatTime();

    final String lowerStatus = status.toLowerCase();
    final Color statusColor = UiUtils.getBookingStatusColor(
      context: context,
      statusVal: lowerStatus,
    );

    return CustomInkWellContainer(
      onTap: () {
        Navigator.pushNamed(
          context,
          bookingDetails,
          arguments: {'bookingId': chatUser.bookingId},
        );
      },
      child: CustomContainer(
        color: context.colors.backgroundPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: Border(
          bottom: BorderSide(color: context.colors.borderDefault),
          top: BorderSide(color: context.colors.borderDefault),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.02),
            offset: Offset(0, 8),
            blurRadius: 16,
            spreadRadius: 0,
          ),
        ],
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: CustomText(
                          firstServiceName,
                          maxLines: 1,
                          fontWeight: FontWeight.w500,
                          fontSize: 16,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      if (moreCount > 0)
                        CustomText(
                          ' +$moreCount ${'more'.translate(context: context)}',
                          fontSize: 12,
                          color: context.colors.textSecondary,
                        ),
                    ],
                  ),
                  Row(
                    children: [
                      CustomSvgPicture(
                        svgImage: AppAssets.calendar,
                        width: 16,
                        height: 16,
                        color: context.colors.iconPrimary,
                        avoideResponsive: true,
                      ),
                      const CustomSizedBox(width: 4),
                      CustomText(
                        formattedDate,
                        fontSize: 12,
                        color: context.colors.textPrimary,
                      ),
                      const CustomSizedBox(width: 8),
                      CustomContainer(
                        height: 12,
                        width: 1,
                        color: context.colors.borderStrong,
                      ),
                      const CustomSizedBox(width: 8),

                      CustomSvgPicture(
                        svgImage: AppAssets.clock,
                        width: 16,
                        height: 16,
                        color: context.colors.iconPrimary,
                        avoideResponsive: true,
                      ),
                      const CustomSizedBox(width: 4),
                      CustomText(
                        formattedTime,
                        fontSize: 12,
                        color: context.colors.textPrimary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (status.isNotEmpty) ...[
              const CustomSizedBox(width: 8),
              CustomContainer(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: UiUtils.borderRadiusOf8,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: CustomText(
                  status.capitalize(),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: statusColor,
                ),
              ),
            ],
            const CustomSizedBox(width: 8),
            CustomSvgPicture(
              svgImage: Directionality.of(context) == TextDirection.rtl
                  ? AppAssets.backArrow
                  : AppAssets.backArrowLtr,
              width: 24,
              height: 24,
              color: context.colors.iconPrimary,
              avoideResponsive: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHandymanBanner(BuildContext context, ChatParticipant handyman) {
    final bool hasImage =
        handyman.profileImage.trim().isNotEmpty &&
        handyman.profileImage.toLowerCase() != 'null';
    return CustomContainer(
      color: context.colors.backgroundPrimary,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      boxShadow: [
        BoxShadow(
          color: context.colors.overlayHeaderShadow,
          offset: const Offset(0, 8),
          blurRadius: 16,
        ),
      ],
      child: Row(
        children: [
          CustomContainer(
            height: 32,
            width: 32,
            shape: BoxShape.circle,
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? CustomCachedNetworkImage(
                    networkImageUrl: handyman.profileImage,
                    fit: BoxFit.cover,
                    height: 32,
                    width: 32,
                  )
                : const CustomSvgPicture(svgImage: AppAssets.user),
          ),
          const CustomSizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomText(
                      handyman.name,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                      color: context.colors.textPrimary,
                    ),
                    const CustomSizedBox(width: 8),
                    CustomContainer(
                      height: 4,
                      width: 4,
                      shape: BoxShape.circle,
                      color: context.colors.backgroundTertiary,
                    ),
                    const CustomSizedBox(width: 8),
                    CustomText(
                      'handyman'.translate(context: context),
                      fontSize: 12,
                      color: context.colors.textBrand,
                    ),
                  ],
                ),
                CustomText(
                  'handymanAddedToChat'.translate(context: context),
                  fontSize: 12,
                  color: context.colors.textSecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

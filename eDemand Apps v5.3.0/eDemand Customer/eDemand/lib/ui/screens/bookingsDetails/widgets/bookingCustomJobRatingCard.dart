import 'package:e_demand/app/generalImports.dart';
import 'package:e_demand/ui/screens/bookingsDetails/rateReviewsScreen.dart';
import 'package:flutter/material.dart';

class BookingCustomJobRatingCard extends StatelessWidget {
  const BookingCustomJobRatingCard({
    required this.booking,
    required this.service,
    required this.onServiceRated,
    super.key,
  });

  final BookingDetailModel booking;
  final BookingDetailsService service;
  final ValueChanged<BookingDetailsService> onServiceRated;

  Future<void> _openRateReviewsScreen(final BuildContext context) async {
    final BookingRepository repository = BookingRepository();
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (final _) => RateReviewsScreen(
          title: 'rateServices'.translate(context: context),
          items: [
            RateableCardConfig(
              avatarUrl: service.image ?? '',
              avatarSize: 40,
              avatarRadius: 8,
              titleWidget: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  CustomText(
                    service.title ?? '',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    maxLines: 1,
                    color: context.colors.textPrimary,
                  ),
                  CustomText(
                    (service.price ?? '0').priceFormat(
                      context,
                      currencySymbol: booking.currencySymbol,
                      decimalPlaces: booking.currencyDecimalPlaces,
                    ),
                    fontSize: 12,
                    color: context.colors.textPrimary,
                  ),
                ],
              ),
              existingRating: service.hasReview ? service.rating : null,
              existingReview: service.review ?? '',
              existingImages: service.reviewImages ?? [],
              onSubmit:
                  ({
                    required final rating,
                    required final review,
                    required final newImages,
                    required final deletedImages,
                  }) => repository.submitReviewToService(
                    serviceId: service.serviceId ?? '',
                    ratingStar: rating.toString(),
                    reviewComment: review,
                    reviewImages: newImages,
                    customJobRequestId: booking.customJobRequest?.id,
                    deletedPastReviewImages: deletedImages,
                  ),
              onSuccess: (final data) {
                onServiceRated(
                  service.copyWith(
                    rating: int.tryParse(data?['rating']?.toString() ?? ''),
                    review: data?['comment']?.toString(),
                    reviewImages: (data?['images'] as List?)
                        ?.map((final e) => e.toString())
                        .toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(final BuildContext context) {
    final bool isRated = service.hasReview;
    return CustomContainer(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: context.colors.surfacePrimary,
      borderRadius: 12,
      child: RatingPromptRow(
        title: 'rateYourExperience'.translate(context: context),
        subtitleKey: 'rateYourExperienceWithService',
        onRate: () => _openRateReviewsScreen(context),
        buttonLabelKey: (isRated ? 'edit' : 'rate').translate(context: context),
      ),
    );
  }
}

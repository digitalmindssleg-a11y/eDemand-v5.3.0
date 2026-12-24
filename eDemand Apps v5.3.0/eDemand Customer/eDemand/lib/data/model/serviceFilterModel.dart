enum ServiceSortBy { topRated, priceHighToLow, priceLowToHigh }

enum ServiceRatingFilter { all, fiveStar, fourStarPlus, threeStarPlus }

enum ServiceDurationFilter {
  lessThan30Min,
  between30To60Min,
  between1To2Hours,
  moreThan2Hours,
}

enum ServiceModeFilter { atDoorstep, atStore }

class ServiceFilterModel {
  final ServiceSortBy? sortBy;
  final ServiceRatingFilter? rating;
  final double? selectedMaxPrice;
  final ServiceDurationFilter? duration;
  final ServiceModeFilter? serviceMode;
  final bool payLaterAllowed;

  const ServiceFilterModel({
    this.sortBy,
    this.rating,
    this.selectedMaxPrice,
    this.duration,
    this.serviceMode,
    this.payLaterAllowed = false,
  });

  bool get isEmpty =>
      sortBy == null &&
      (rating == null || rating == ServiceRatingFilter.all) &&
      selectedMaxPrice == null &&
      duration == null &&
      serviceMode == null &&
      !payLaterAllowed;

  ServiceFilterModel copyWith({
    ServiceSortBy? sortBy,
    ServiceRatingFilter? rating,
    double? selectedMaxPrice,
    ServiceDurationFilter? duration,
    ServiceModeFilter? serviceMode,
    bool? payLaterAllowed,
    bool clearSort = false,
    bool clearRating = false,
    bool clearPrice = false,
    bool clearDuration = false,
    bool clearServiceMode = false,
  }) {
    return ServiceFilterModel(
      sortBy: clearSort ? null : (sortBy ?? this.sortBy),
      rating: clearRating ? null : (rating ?? this.rating),
      selectedMaxPrice: clearPrice
          ? null
          : (selectedMaxPrice ?? this.selectedMaxPrice),
      duration: clearDuration ? null : (duration ?? this.duration),
      serviceMode: clearServiceMode ? null : (serviceMode ?? this.serviceMode),
      payLaterAllowed: payLaterAllowed ?? this.payLaterAllowed,
    );
  }

  String? get apiSortBy {
    switch (sortBy) {
      case ServiceSortBy.topRated:
        return 'highly_rated';
      case ServiceSortBy.priceHighToLow:
        return 'price_high_to_low';
      case ServiceSortBy.priceLowToHigh:
        return 'price_low_to_high';
      case null:
        return null;
    }
  }

  double? get apiRatingMin {
    switch (rating) {
      case ServiceRatingFilter.fiveStar:
        return 5.0;
      case ServiceRatingFilter.fourStarPlus:
        return 4.0;
      case ServiceRatingFilter.threeStarPlus:
        return 3.0;
      case ServiceRatingFilter.all:
      case null:
        return null;
    }
  }

  double? get apiPriceMax => selectedMaxPrice;

  int? get apiDurationMin {
    switch (duration) {
      case ServiceDurationFilter.lessThan30Min:
        return null;
      case ServiceDurationFilter.between30To60Min:
        return 30;
      case ServiceDurationFilter.between1To2Hours:
        return 60;
      case ServiceDurationFilter.moreThan2Hours:
        return 120;
      case null:
        return null;
    }
  }

  int? get apiDurationMax {
    switch (duration) {
      case ServiceDurationFilter.lessThan30Min:
        return 30;
      case ServiceDurationFilter.between30To60Min:
        return 60;
      case ServiceDurationFilter.between1To2Hours:
        return 120;
      case ServiceDurationFilter.moreThan2Hours:
        return null;
      case null:
        return null;
    }
  }

  String? get apiServiceMode {
    switch (serviceMode) {
      case ServiceModeFilter.atDoorstep:
        return 'at_doorstep';
      case ServiceModeFilter.atStore:
        return 'at_store';
      case null:
        return null;
    }
  }

  int? get apiPayLaterAllowed => payLaterAllowed ? 1 : null;
}

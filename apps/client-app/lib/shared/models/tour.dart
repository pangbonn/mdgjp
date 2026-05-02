import 'package:freezed_annotation/freezed_annotation.dart';

part 'tour.freezed.dart';
part 'tour.g.dart';

@freezed
class Tour with _$Tour {
  const factory Tour({
    required String id,
    @JsonKey(name: 'title_th') required String titleTh,
    @JsonKey(name: 'title_en') String? titleEn,
    required String location,
    required String category,
    @JsonKey(name: 'duration_days')   required int durationDays,
    @JsonKey(name: 'duration_nights') required int durationNights,
    @JsonKey(name: 'min_age')         int? minAge,
    @JsonKey(name: 'cover_image_url') String? coverImageUrl,
    @JsonKey(name: 'gallery_urls')    List<String>? galleryUrls,
    @JsonKey(name: 'avg_rating')      double? avgRating,
    @JsonKey(name: 'review_count')    int? reviewCount,
    @JsonKey(name: 'booking_count')   int? bookingCount,
    @JsonKey(name: 'total_available_seats') int? totalAvailableSeats,
    @JsonKey(name: 'min_price')       double? minPrice,
    @JsonKey(name: 'is_featured')     bool? isFeatured,
    @JsonKey(name: 'description_th')  String? descriptionTh,
    String? highlights,
  }) = _Tour;

  factory Tour.fromJson(Map<String, dynamic> json) => _$TourFromJson(json);
}

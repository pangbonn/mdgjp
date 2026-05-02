import 'package:freezed_annotation/freezed_annotation.dart';

part 'review.freezed.dart';
part 'review.g.dart';

@freezed
class Review with _$Review {
  const factory Review({
    required String id,
    @JsonKey(name: 'booking_id')    String? bookingId,
    @JsonKey(name: 'tour_id')       String? tourId,
    required String name,
    @JsonKey(name: 'avatar_url')    String? avatarUrl,
    @JsonKey(name: 'trip_name')     String? tripName,
    required String body,
    int? rating,
    @JsonKey(name: 'photo_urls')    List<String>? photoUrls,
    required String status,
    required String source,
    @JsonKey(name: 'is_active')     @Default(false) bool isActive,
    @JsonKey(name: 'review_token')  String? reviewToken,
    @JsonKey(name: 'sort_order')    int? sortOrder,
    @JsonKey(name: 'created_at')    String? createdAt,
  }) = _Review;

  factory Review.fromJson(Map<String, dynamic> json) => _$ReviewFromJson(json);
}

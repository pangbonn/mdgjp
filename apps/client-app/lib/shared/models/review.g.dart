// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ReviewImpl _$$ReviewImplFromJson(Map<String, dynamic> json) => _$ReviewImpl(
  id: json['id'] as String,
  bookingId: json['booking_id'] as String?,
  tourId: json['tour_id'] as String?,
  name: json['name'] as String,
  avatarUrl: json['avatar_url'] as String?,
  tripName: json['trip_name'] as String?,
  body: json['body'] as String,
  rating: (json['rating'] as num?)?.toInt(),
  photoUrls: (json['photo_urls'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  status: json['status'] as String,
  source: json['source'] as String,
  isActive: json['is_active'] as bool? ?? false,
  reviewToken: json['review_token'] as String?,
  sortOrder: (json['sort_order'] as num?)?.toInt(),
  createdAt: json['created_at'] as String?,
);

Map<String, dynamic> _$$ReviewImplToJson(_$ReviewImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'booking_id': instance.bookingId,
      'tour_id': instance.tourId,
      'name': instance.name,
      'avatar_url': instance.avatarUrl,
      'trip_name': instance.tripName,
      'body': instance.body,
      'rating': instance.rating,
      'photo_urls': instance.photoUrls,
      'status': instance.status,
      'source': instance.source,
      'is_active': instance.isActive,
      'review_token': instance.reviewToken,
      'sort_order': instance.sortOrder,
      'created_at': instance.createdAt,
    };

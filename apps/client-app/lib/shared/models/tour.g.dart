// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tour.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TourImpl _$$TourImplFromJson(Map<String, dynamic> json) => _$TourImpl(
  id: json['id'] as String,
  titleTh: json['title_th'] as String,
  titleEn: json['title_en'] as String?,
  location: json['location'] as String,
  category: json['category'] as String,
  durationDays: (json['duration_days'] as num).toInt(),
  durationNights: (json['duration_nights'] as num).toInt(),
  minAge: (json['min_age'] as num?)?.toInt(),
  coverImageUrl: json['cover_image_url'] as String?,
  galleryUrls: (json['gallery_urls'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  avgRating: (json['avg_rating'] as num?)?.toDouble(),
  reviewCount: (json['review_count'] as num?)?.toInt(),
  bookingCount: (json['booking_count'] as num?)?.toInt(),
  totalAvailableSeats: (json['total_available_seats'] as num?)?.toInt(),
  minPrice: (json['min_price'] as num?)?.toDouble(),
  isFeatured: json['is_featured'] as bool?,
  descriptionTh: json['description_th'] as String?,
  highlights: json['highlights'] as String?,
);

Map<String, dynamic> _$$TourImplToJson(_$TourImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title_th': instance.titleTh,
      'title_en': instance.titleEn,
      'location': instance.location,
      'category': instance.category,
      'duration_days': instance.durationDays,
      'duration_nights': instance.durationNights,
      'min_age': instance.minAge,
      'cover_image_url': instance.coverImageUrl,
      'gallery_urls': instance.galleryUrls,
      'avg_rating': instance.avgRating,
      'review_count': instance.reviewCount,
      'booking_count': instance.bookingCount,
      'total_available_seats': instance.totalAvailableSeats,
      'min_price': instance.minPrice,
      'is_featured': instance.isFeatured,
      'description_th': instance.descriptionTh,
      'highlights': instance.highlights,
    };

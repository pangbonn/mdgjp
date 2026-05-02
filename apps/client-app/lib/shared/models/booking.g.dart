// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$PackageSummaryImpl _$$PackageSummaryImplFromJson(Map<String, dynamic> json) =>
    _$PackageSummaryImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      departureDate: json['departure_date'] as String?,
      returnDate: json['return_date'] as String?,
      tourId: json['tour_id'] as String?,
      tours: json['tours'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$$PackageSummaryImplToJson(
  _$PackageSummaryImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'departure_date': instance.departureDate,
  'return_date': instance.returnDate,
  'tour_id': instance.tourId,
  'tours': instance.tours,
};

_$BookingImpl _$$BookingImplFromJson(Map<String, dynamic> json) =>
    _$BookingImpl(
      id: json['id'] as String,
      bookingCode: json['booking_code'] as String,
      status: json['status'] as String,
      totalPrice: (json['total_price'] as num).toDouble(),
      packageId: json['package_id'] as String?,
      package: json['packages'] == null
          ? null
          : PackageSummary.fromJson(json['packages'] as Map<String, dynamic>),
      payments: (json['payments'] as List<dynamic>?)
          ?.map((e) => Payment.fromJson(e as Map<String, dynamic>))
          .toList(),
      travelers: (json['travelers'] as List<dynamic>?)
          ?.map((e) => Traveler.fromJson(e as Map<String, dynamic>))
          .toList(),
      isWalkIn: json['is_walk_in'] as bool?,
      createdAt: json['created_at'] as String?,
      notes: json['notes'] as String?,
    );

Map<String, dynamic> _$$BookingImplToJson(_$BookingImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'booking_code': instance.bookingCode,
      'status': instance.status,
      'total_price': instance.totalPrice,
      'package_id': instance.packageId,
      'packages': instance.package,
      'payments': instance.payments,
      'travelers': instance.travelers,
      'is_walk_in': instance.isWalkIn,
      'created_at': instance.createdAt,
      'notes': instance.notes,
    };

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'package.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TourPackageImpl _$$TourPackageImplFromJson(Map<String, dynamic> json) =>
    _$TourPackageImpl(
      id: json['id'] as String,
      tourId: json['tour_id'] as String,
      name: json['name'] as String,
      departureDate: json['departure_date'] as String,
      returnDate: json['return_date'] as String,
      priceAdult: (json['price_adult'] as num).toDouble(),
      priceChild: (json['price_child'] as num?)?.toDouble(),
      availableSeats: (json['available_seats'] as num).toInt(),
      totalSeats: (json['total_seats'] as num).toInt(),
      inclusions: (json['inclusions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      exclusions: (json['exclusions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      status: json['status'] as String,
    );

Map<String, dynamic> _$$TourPackageImplToJson(_$TourPackageImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'tour_id': instance.tourId,
      'name': instance.name,
      'departure_date': instance.departureDate,
      'return_date': instance.returnDate,
      'price_adult': instance.priceAdult,
      'price_child': instance.priceChild,
      'available_seats': instance.availableSeats,
      'total_seats': instance.totalSeats,
      'inclusions': instance.inclusions,
      'exclusions': instance.exclusions,
      'status': instance.status,
    };

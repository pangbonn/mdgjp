// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'traveler.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TravelerImpl _$$TravelerImplFromJson(Map<String, dynamic> json) =>
    _$TravelerImpl(
      id: json['id'] as String?,
      bookingId: json['booking_id'] as String?,
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      phone: json['phone'] as String?,
      isLead: json['is_lead'] as bool? ?? false,
      travelerType: json['traveler_type'] as String? ?? 'adult',
      idCardUrl: json['id_card_url'] as String?,
    );

Map<String, dynamic> _$$TravelerImplToJson(_$TravelerImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'booking_id': instance.bookingId,
      'first_name': instance.firstName,
      'last_name': instance.lastName,
      'phone': instance.phone,
      'is_lead': instance.isLead,
      'traveler_type': instance.travelerType,
      'id_card_url': instance.idCardUrl,
    };

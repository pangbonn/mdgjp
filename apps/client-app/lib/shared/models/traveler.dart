import 'package:freezed_annotation/freezed_annotation.dart';

part 'traveler.freezed.dart';
part 'traveler.g.dart';

@freezed
class Traveler with _$Traveler {
  const factory Traveler({
    String? id,
    @JsonKey(name: 'booking_id')  String? bookingId,
    @JsonKey(name: 'first_name')  required String firstName,
    @JsonKey(name: 'last_name')   required String lastName,
    String? phone,
    @JsonKey(name: 'is_lead')     @Default(false) bool isLead,
    @JsonKey(name: 'traveler_type') @Default('adult') String travelerType,
    @JsonKey(name: 'id_card_url') String? idCardUrl,
  }) = _Traveler;

  factory Traveler.fromJson(Map<String, dynamic> json) => _$TravelerFromJson(json);
}

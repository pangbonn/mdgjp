import 'package:freezed_annotation/freezed_annotation.dart';
import 'payment.dart';
import 'traveler.dart';

part 'booking.freezed.dart';
part 'booking.g.dart';

@freezed
class PackageSummary with _$PackageSummary {
  const factory PackageSummary({
    required String id,
    required String name,
    @JsonKey(name: 'departure_date') String? departureDate,
    @JsonKey(name: 'return_date')    String? returnDate,
    @JsonKey(name: 'tour_id')        String? tourId,
    Map<String, dynamic>? tours,
  }) = _PackageSummary;

  factory PackageSummary.fromJson(Map<String, dynamic> json) => _$PackageSummaryFromJson(json);
}

@freezed
class Booking with _$Booking {
  const factory Booking({
    required String id,
    @JsonKey(name: 'booking_code') required String bookingCode,
    required String status,
    @JsonKey(name: 'total_price')  required double totalPrice,
    @JsonKey(name: 'package_id')   String? packageId,
    @JsonKey(name: 'packages')     PackageSummary? package,
    List<Payment>? payments,
    List<Traveler>? travelers,
    @JsonKey(name: 'is_walk_in')   bool? isWalkIn,
    @JsonKey(name: 'created_at')   String? createdAt,
    @JsonKey(name: 'notes')        String? notes,
  }) = _Booking;

  factory Booking.fromJson(Map<String, dynamic> json) => _$BookingFromJson(json);
}

import 'package:freezed_annotation/freezed_annotation.dart';

part 'package.freezed.dart';
part 'package.g.dart';

@freezed
class TourPackage with _$TourPackage {
  const factory TourPackage({
    required String id,
    @JsonKey(name: 'tour_id')        required String tourId,
    required String name,
    @JsonKey(name: 'departure_date') required String departureDate,
    @JsonKey(name: 'return_date')    required String returnDate,
    @JsonKey(name: 'price_adult')    required double priceAdult,
    @JsonKey(name: 'price_child')    double? priceChild,
    @JsonKey(name: 'available_seats') required int availableSeats,
    @JsonKey(name: 'total_seats')    required int totalSeats,
    List<String>? inclusions,
    List<String>? exclusions,
    required String status,
  }) = _TourPackage;

  factory TourPackage.fromJson(Map<String, dynamic> json) => _$TourPackageFromJson(json);
}

import 'package:freezed_annotation/freezed_annotation.dart';

part 'payment.freezed.dart';
part 'payment.g.dart';

@freezed
class Payment with _$Payment {
  const factory Payment({
    String? id,
    @JsonKey(name: 'booking_id')    String? bookingId,
    required double amount,
    @JsonKey(name: 'payment_type')  @Default('deposit') String paymentType,
    @JsonKey(name: 'payment_method') String? paymentMethod,
    @JsonKey(name: 'slip_url')      String? slipUrl,
    required String status,
    @JsonKey(name: 'paid_at')       String? paidAt,
    @JsonKey(name: 'created_at')    String? createdAt,
  }) = _Payment;

  factory Payment.fromJson(Map<String, dynamic> json) => _$PaymentFromJson(json);
}

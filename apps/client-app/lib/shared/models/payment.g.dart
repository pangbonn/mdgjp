// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$PaymentImpl _$$PaymentImplFromJson(Map<String, dynamic> json) =>
    _$PaymentImpl(
      id: json['id'] as String?,
      bookingId: json['booking_id'] as String?,
      amount: (json['amount'] as num).toDouble(),
      paymentType: json['payment_type'] as String? ?? 'deposit',
      paymentMethod: json['payment_method'] as String?,
      slipUrl: json['slip_url'] as String?,
      status: json['status'] as String,
      paidAt: json['paid_at'] as String?,
      createdAt: json['created_at'] as String?,
    );

Map<String, dynamic> _$$PaymentImplToJson(_$PaymentImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'booking_id': instance.bookingId,
      'amount': instance.amount,
      'payment_type': instance.paymentType,
      'payment_method': instance.paymentMethod,
      'slip_url': instance.slipUrl,
      'status': instance.status,
      'paid_at': instance.paidAt,
      'created_at': instance.createdAt,
    };

// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'traveler.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Traveler _$TravelerFromJson(Map<String, dynamic> json) {
  return _Traveler.fromJson(json);
}

/// @nodoc
mixin _$Traveler {
  String? get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'booking_id')
  String? get bookingId => throw _privateConstructorUsedError;
  @JsonKey(name: 'first_name')
  String get firstName => throw _privateConstructorUsedError;
  @JsonKey(name: 'last_name')
  String get lastName => throw _privateConstructorUsedError;
  String? get phone => throw _privateConstructorUsedError;
  @JsonKey(name: 'is_lead')
  bool get isLead => throw _privateConstructorUsedError;
  @JsonKey(name: 'traveler_type')
  String get travelerType => throw _privateConstructorUsedError;
  @JsonKey(name: 'id_card_url')
  String? get idCardUrl => throw _privateConstructorUsedError;

  /// Serializes this Traveler to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Traveler
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TravelerCopyWith<Traveler> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TravelerCopyWith<$Res> {
  factory $TravelerCopyWith(Traveler value, $Res Function(Traveler) then) =
      _$TravelerCopyWithImpl<$Res, Traveler>;
  @useResult
  $Res call({
    String? id,
    @JsonKey(name: 'booking_id') String? bookingId,
    @JsonKey(name: 'first_name') String firstName,
    @JsonKey(name: 'last_name') String lastName,
    String? phone,
    @JsonKey(name: 'is_lead') bool isLead,
    @JsonKey(name: 'traveler_type') String travelerType,
    @JsonKey(name: 'id_card_url') String? idCardUrl,
  });
}

/// @nodoc
class _$TravelerCopyWithImpl<$Res, $Val extends Traveler>
    implements $TravelerCopyWith<$Res> {
  _$TravelerCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Traveler
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? bookingId = freezed,
    Object? firstName = null,
    Object? lastName = null,
    Object? phone = freezed,
    Object? isLead = null,
    Object? travelerType = null,
    Object? idCardUrl = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: freezed == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String?,
            bookingId: freezed == bookingId
                ? _value.bookingId
                : bookingId // ignore: cast_nullable_to_non_nullable
                      as String?,
            firstName: null == firstName
                ? _value.firstName
                : firstName // ignore: cast_nullable_to_non_nullable
                      as String,
            lastName: null == lastName
                ? _value.lastName
                : lastName // ignore: cast_nullable_to_non_nullable
                      as String,
            phone: freezed == phone
                ? _value.phone
                : phone // ignore: cast_nullable_to_non_nullable
                      as String?,
            isLead: null == isLead
                ? _value.isLead
                : isLead // ignore: cast_nullable_to_non_nullable
                      as bool,
            travelerType: null == travelerType
                ? _value.travelerType
                : travelerType // ignore: cast_nullable_to_non_nullable
                      as String,
            idCardUrl: freezed == idCardUrl
                ? _value.idCardUrl
                : idCardUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TravelerImplCopyWith<$Res>
    implements $TravelerCopyWith<$Res> {
  factory _$$TravelerImplCopyWith(
    _$TravelerImpl value,
    $Res Function(_$TravelerImpl) then,
  ) = __$$TravelerImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String? id,
    @JsonKey(name: 'booking_id') String? bookingId,
    @JsonKey(name: 'first_name') String firstName,
    @JsonKey(name: 'last_name') String lastName,
    String? phone,
    @JsonKey(name: 'is_lead') bool isLead,
    @JsonKey(name: 'traveler_type') String travelerType,
    @JsonKey(name: 'id_card_url') String? idCardUrl,
  });
}

/// @nodoc
class __$$TravelerImplCopyWithImpl<$Res>
    extends _$TravelerCopyWithImpl<$Res, _$TravelerImpl>
    implements _$$TravelerImplCopyWith<$Res> {
  __$$TravelerImplCopyWithImpl(
    _$TravelerImpl _value,
    $Res Function(_$TravelerImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Traveler
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? bookingId = freezed,
    Object? firstName = null,
    Object? lastName = null,
    Object? phone = freezed,
    Object? isLead = null,
    Object? travelerType = null,
    Object? idCardUrl = freezed,
  }) {
    return _then(
      _$TravelerImpl(
        id: freezed == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String?,
        bookingId: freezed == bookingId
            ? _value.bookingId
            : bookingId // ignore: cast_nullable_to_non_nullable
                  as String?,
        firstName: null == firstName
            ? _value.firstName
            : firstName // ignore: cast_nullable_to_non_nullable
                  as String,
        lastName: null == lastName
            ? _value.lastName
            : lastName // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: freezed == phone
            ? _value.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String?,
        isLead: null == isLead
            ? _value.isLead
            : isLead // ignore: cast_nullable_to_non_nullable
                  as bool,
        travelerType: null == travelerType
            ? _value.travelerType
            : travelerType // ignore: cast_nullable_to_non_nullable
                  as String,
        idCardUrl: freezed == idCardUrl
            ? _value.idCardUrl
            : idCardUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TravelerImpl implements _Traveler {
  const _$TravelerImpl({
    this.id,
    @JsonKey(name: 'booking_id') this.bookingId,
    @JsonKey(name: 'first_name') required this.firstName,
    @JsonKey(name: 'last_name') required this.lastName,
    this.phone,
    @JsonKey(name: 'is_lead') this.isLead = false,
    @JsonKey(name: 'traveler_type') this.travelerType = 'adult',
    @JsonKey(name: 'id_card_url') this.idCardUrl,
  });

  factory _$TravelerImpl.fromJson(Map<String, dynamic> json) =>
      _$$TravelerImplFromJson(json);

  @override
  final String? id;
  @override
  @JsonKey(name: 'booking_id')
  final String? bookingId;
  @override
  @JsonKey(name: 'first_name')
  final String firstName;
  @override
  @JsonKey(name: 'last_name')
  final String lastName;
  @override
  final String? phone;
  @override
  @JsonKey(name: 'is_lead')
  final bool isLead;
  @override
  @JsonKey(name: 'traveler_type')
  final String travelerType;
  @override
  @JsonKey(name: 'id_card_url')
  final String? idCardUrl;

  @override
  String toString() {
    return 'Traveler(id: $id, bookingId: $bookingId, firstName: $firstName, lastName: $lastName, phone: $phone, isLead: $isLead, travelerType: $travelerType, idCardUrl: $idCardUrl)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TravelerImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.bookingId, bookingId) ||
                other.bookingId == bookingId) &&
            (identical(other.firstName, firstName) ||
                other.firstName == firstName) &&
            (identical(other.lastName, lastName) ||
                other.lastName == lastName) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.isLead, isLead) || other.isLead == isLead) &&
            (identical(other.travelerType, travelerType) ||
                other.travelerType == travelerType) &&
            (identical(other.idCardUrl, idCardUrl) ||
                other.idCardUrl == idCardUrl));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    bookingId,
    firstName,
    lastName,
    phone,
    isLead,
    travelerType,
    idCardUrl,
  );

  /// Create a copy of Traveler
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TravelerImplCopyWith<_$TravelerImpl> get copyWith =>
      __$$TravelerImplCopyWithImpl<_$TravelerImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TravelerImplToJson(this);
  }
}

abstract class _Traveler implements Traveler {
  const factory _Traveler({
    final String? id,
    @JsonKey(name: 'booking_id') final String? bookingId,
    @JsonKey(name: 'first_name') required final String firstName,
    @JsonKey(name: 'last_name') required final String lastName,
    final String? phone,
    @JsonKey(name: 'is_lead') final bool isLead,
    @JsonKey(name: 'traveler_type') final String travelerType,
    @JsonKey(name: 'id_card_url') final String? idCardUrl,
  }) = _$TravelerImpl;

  factory _Traveler.fromJson(Map<String, dynamic> json) =
      _$TravelerImpl.fromJson;

  @override
  String? get id;
  @override
  @JsonKey(name: 'booking_id')
  String? get bookingId;
  @override
  @JsonKey(name: 'first_name')
  String get firstName;
  @override
  @JsonKey(name: 'last_name')
  String get lastName;
  @override
  String? get phone;
  @override
  @JsonKey(name: 'is_lead')
  bool get isLead;
  @override
  @JsonKey(name: 'traveler_type')
  String get travelerType;
  @override
  @JsonKey(name: 'id_card_url')
  String? get idCardUrl;

  /// Create a copy of Traveler
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TravelerImplCopyWith<_$TravelerImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

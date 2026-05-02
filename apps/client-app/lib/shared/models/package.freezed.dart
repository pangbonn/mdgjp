// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'package.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

TourPackage _$TourPackageFromJson(Map<String, dynamic> json) {
  return _TourPackage.fromJson(json);
}

/// @nodoc
mixin _$TourPackage {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'tour_id')
  String get tourId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  @JsonKey(name: 'departure_date')
  String get departureDate => throw _privateConstructorUsedError;
  @JsonKey(name: 'return_date')
  String get returnDate => throw _privateConstructorUsedError;
  @JsonKey(name: 'price_adult')
  double get priceAdult => throw _privateConstructorUsedError;
  @JsonKey(name: 'price_child')
  double? get priceChild => throw _privateConstructorUsedError;
  @JsonKey(name: 'available_seats')
  int get availableSeats => throw _privateConstructorUsedError;
  @JsonKey(name: 'total_seats')
  int get totalSeats => throw _privateConstructorUsedError;
  List<String>? get inclusions => throw _privateConstructorUsedError;
  List<String>? get exclusions => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;

  /// Serializes this TourPackage to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TourPackage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TourPackageCopyWith<TourPackage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TourPackageCopyWith<$Res> {
  factory $TourPackageCopyWith(
    TourPackage value,
    $Res Function(TourPackage) then,
  ) = _$TourPackageCopyWithImpl<$Res, TourPackage>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'tour_id') String tourId,
    String name,
    @JsonKey(name: 'departure_date') String departureDate,
    @JsonKey(name: 'return_date') String returnDate,
    @JsonKey(name: 'price_adult') double priceAdult,
    @JsonKey(name: 'price_child') double? priceChild,
    @JsonKey(name: 'available_seats') int availableSeats,
    @JsonKey(name: 'total_seats') int totalSeats,
    List<String>? inclusions,
    List<String>? exclusions,
    String status,
  });
}

/// @nodoc
class _$TourPackageCopyWithImpl<$Res, $Val extends TourPackage>
    implements $TourPackageCopyWith<$Res> {
  _$TourPackageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TourPackage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? tourId = null,
    Object? name = null,
    Object? departureDate = null,
    Object? returnDate = null,
    Object? priceAdult = null,
    Object? priceChild = freezed,
    Object? availableSeats = null,
    Object? totalSeats = null,
    Object? inclusions = freezed,
    Object? exclusions = freezed,
    Object? status = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            tourId: null == tourId
                ? _value.tourId
                : tourId // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            departureDate: null == departureDate
                ? _value.departureDate
                : departureDate // ignore: cast_nullable_to_non_nullable
                      as String,
            returnDate: null == returnDate
                ? _value.returnDate
                : returnDate // ignore: cast_nullable_to_non_nullable
                      as String,
            priceAdult: null == priceAdult
                ? _value.priceAdult
                : priceAdult // ignore: cast_nullable_to_non_nullable
                      as double,
            priceChild: freezed == priceChild
                ? _value.priceChild
                : priceChild // ignore: cast_nullable_to_non_nullable
                      as double?,
            availableSeats: null == availableSeats
                ? _value.availableSeats
                : availableSeats // ignore: cast_nullable_to_non_nullable
                      as int,
            totalSeats: null == totalSeats
                ? _value.totalSeats
                : totalSeats // ignore: cast_nullable_to_non_nullable
                      as int,
            inclusions: freezed == inclusions
                ? _value.inclusions
                : inclusions // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            exclusions: freezed == exclusions
                ? _value.exclusions
                : exclusions // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TourPackageImplCopyWith<$Res>
    implements $TourPackageCopyWith<$Res> {
  factory _$$TourPackageImplCopyWith(
    _$TourPackageImpl value,
    $Res Function(_$TourPackageImpl) then,
  ) = __$$TourPackageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'tour_id') String tourId,
    String name,
    @JsonKey(name: 'departure_date') String departureDate,
    @JsonKey(name: 'return_date') String returnDate,
    @JsonKey(name: 'price_adult') double priceAdult,
    @JsonKey(name: 'price_child') double? priceChild,
    @JsonKey(name: 'available_seats') int availableSeats,
    @JsonKey(name: 'total_seats') int totalSeats,
    List<String>? inclusions,
    List<String>? exclusions,
    String status,
  });
}

/// @nodoc
class __$$TourPackageImplCopyWithImpl<$Res>
    extends _$TourPackageCopyWithImpl<$Res, _$TourPackageImpl>
    implements _$$TourPackageImplCopyWith<$Res> {
  __$$TourPackageImplCopyWithImpl(
    _$TourPackageImpl _value,
    $Res Function(_$TourPackageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TourPackage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? tourId = null,
    Object? name = null,
    Object? departureDate = null,
    Object? returnDate = null,
    Object? priceAdult = null,
    Object? priceChild = freezed,
    Object? availableSeats = null,
    Object? totalSeats = null,
    Object? inclusions = freezed,
    Object? exclusions = freezed,
    Object? status = null,
  }) {
    return _then(
      _$TourPackageImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        tourId: null == tourId
            ? _value.tourId
            : tourId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        departureDate: null == departureDate
            ? _value.departureDate
            : departureDate // ignore: cast_nullable_to_non_nullable
                  as String,
        returnDate: null == returnDate
            ? _value.returnDate
            : returnDate // ignore: cast_nullable_to_non_nullable
                  as String,
        priceAdult: null == priceAdult
            ? _value.priceAdult
            : priceAdult // ignore: cast_nullable_to_non_nullable
                  as double,
        priceChild: freezed == priceChild
            ? _value.priceChild
            : priceChild // ignore: cast_nullable_to_non_nullable
                  as double?,
        availableSeats: null == availableSeats
            ? _value.availableSeats
            : availableSeats // ignore: cast_nullable_to_non_nullable
                  as int,
        totalSeats: null == totalSeats
            ? _value.totalSeats
            : totalSeats // ignore: cast_nullable_to_non_nullable
                  as int,
        inclusions: freezed == inclusions
            ? _value._inclusions
            : inclusions // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        exclusions: freezed == exclusions
            ? _value._exclusions
            : exclusions // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TourPackageImpl implements _TourPackage {
  const _$TourPackageImpl({
    required this.id,
    @JsonKey(name: 'tour_id') required this.tourId,
    required this.name,
    @JsonKey(name: 'departure_date') required this.departureDate,
    @JsonKey(name: 'return_date') required this.returnDate,
    @JsonKey(name: 'price_adult') required this.priceAdult,
    @JsonKey(name: 'price_child') this.priceChild,
    @JsonKey(name: 'available_seats') required this.availableSeats,
    @JsonKey(name: 'total_seats') required this.totalSeats,
    final List<String>? inclusions,
    final List<String>? exclusions,
    required this.status,
  }) : _inclusions = inclusions,
       _exclusions = exclusions;

  factory _$TourPackageImpl.fromJson(Map<String, dynamic> json) =>
      _$$TourPackageImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'tour_id')
  final String tourId;
  @override
  final String name;
  @override
  @JsonKey(name: 'departure_date')
  final String departureDate;
  @override
  @JsonKey(name: 'return_date')
  final String returnDate;
  @override
  @JsonKey(name: 'price_adult')
  final double priceAdult;
  @override
  @JsonKey(name: 'price_child')
  final double? priceChild;
  @override
  @JsonKey(name: 'available_seats')
  final int availableSeats;
  @override
  @JsonKey(name: 'total_seats')
  final int totalSeats;
  final List<String>? _inclusions;
  @override
  List<String>? get inclusions {
    final value = _inclusions;
    if (value == null) return null;
    if (_inclusions is EqualUnmodifiableListView) return _inclusions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  final List<String>? _exclusions;
  @override
  List<String>? get exclusions {
    final value = _exclusions;
    if (value == null) return null;
    if (_exclusions is EqualUnmodifiableListView) return _exclusions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final String status;

  @override
  String toString() {
    return 'TourPackage(id: $id, tourId: $tourId, name: $name, departureDate: $departureDate, returnDate: $returnDate, priceAdult: $priceAdult, priceChild: $priceChild, availableSeats: $availableSeats, totalSeats: $totalSeats, inclusions: $inclusions, exclusions: $exclusions, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TourPackageImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.tourId, tourId) || other.tourId == tourId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.departureDate, departureDate) ||
                other.departureDate == departureDate) &&
            (identical(other.returnDate, returnDate) ||
                other.returnDate == returnDate) &&
            (identical(other.priceAdult, priceAdult) ||
                other.priceAdult == priceAdult) &&
            (identical(other.priceChild, priceChild) ||
                other.priceChild == priceChild) &&
            (identical(other.availableSeats, availableSeats) ||
                other.availableSeats == availableSeats) &&
            (identical(other.totalSeats, totalSeats) ||
                other.totalSeats == totalSeats) &&
            const DeepCollectionEquality().equals(
              other._inclusions,
              _inclusions,
            ) &&
            const DeepCollectionEquality().equals(
              other._exclusions,
              _exclusions,
            ) &&
            (identical(other.status, status) || other.status == status));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    tourId,
    name,
    departureDate,
    returnDate,
    priceAdult,
    priceChild,
    availableSeats,
    totalSeats,
    const DeepCollectionEquality().hash(_inclusions),
    const DeepCollectionEquality().hash(_exclusions),
    status,
  );

  /// Create a copy of TourPackage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TourPackageImplCopyWith<_$TourPackageImpl> get copyWith =>
      __$$TourPackageImplCopyWithImpl<_$TourPackageImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TourPackageImplToJson(this);
  }
}

abstract class _TourPackage implements TourPackage {
  const factory _TourPackage({
    required final String id,
    @JsonKey(name: 'tour_id') required final String tourId,
    required final String name,
    @JsonKey(name: 'departure_date') required final String departureDate,
    @JsonKey(name: 'return_date') required final String returnDate,
    @JsonKey(name: 'price_adult') required final double priceAdult,
    @JsonKey(name: 'price_child') final double? priceChild,
    @JsonKey(name: 'available_seats') required final int availableSeats,
    @JsonKey(name: 'total_seats') required final int totalSeats,
    final List<String>? inclusions,
    final List<String>? exclusions,
    required final String status,
  }) = _$TourPackageImpl;

  factory _TourPackage.fromJson(Map<String, dynamic> json) =
      _$TourPackageImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'tour_id')
  String get tourId;
  @override
  String get name;
  @override
  @JsonKey(name: 'departure_date')
  String get departureDate;
  @override
  @JsonKey(name: 'return_date')
  String get returnDate;
  @override
  @JsonKey(name: 'price_adult')
  double get priceAdult;
  @override
  @JsonKey(name: 'price_child')
  double? get priceChild;
  @override
  @JsonKey(name: 'available_seats')
  int get availableSeats;
  @override
  @JsonKey(name: 'total_seats')
  int get totalSeats;
  @override
  List<String>? get inclusions;
  @override
  List<String>? get exclusions;
  @override
  String get status;

  /// Create a copy of TourPackage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TourPackageImplCopyWith<_$TourPackageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

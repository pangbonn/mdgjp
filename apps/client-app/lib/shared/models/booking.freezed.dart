// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

PackageSummary _$PackageSummaryFromJson(Map<String, dynamic> json) {
  return _PackageSummary.fromJson(json);
}

/// @nodoc
mixin _$PackageSummary {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  @JsonKey(name: 'departure_date')
  String? get departureDate => throw _privateConstructorUsedError;
  @JsonKey(name: 'return_date')
  String? get returnDate => throw _privateConstructorUsedError;
  @JsonKey(name: 'tour_id')
  String? get tourId => throw _privateConstructorUsedError;
  Map<String, dynamic>? get tours => throw _privateConstructorUsedError;

  /// Serializes this PackageSummary to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of PackageSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $PackageSummaryCopyWith<PackageSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PackageSummaryCopyWith<$Res> {
  factory $PackageSummaryCopyWith(
    PackageSummary value,
    $Res Function(PackageSummary) then,
  ) = _$PackageSummaryCopyWithImpl<$Res, PackageSummary>;
  @useResult
  $Res call({
    String id,
    String name,
    @JsonKey(name: 'departure_date') String? departureDate,
    @JsonKey(name: 'return_date') String? returnDate,
    @JsonKey(name: 'tour_id') String? tourId,
    Map<String, dynamic>? tours,
  });
}

/// @nodoc
class _$PackageSummaryCopyWithImpl<$Res, $Val extends PackageSummary>
    implements $PackageSummaryCopyWith<$Res> {
  _$PackageSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of PackageSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? departureDate = freezed,
    Object? returnDate = freezed,
    Object? tourId = freezed,
    Object? tours = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            departureDate: freezed == departureDate
                ? _value.departureDate
                : departureDate // ignore: cast_nullable_to_non_nullable
                      as String?,
            returnDate: freezed == returnDate
                ? _value.returnDate
                : returnDate // ignore: cast_nullable_to_non_nullable
                      as String?,
            tourId: freezed == tourId
                ? _value.tourId
                : tourId // ignore: cast_nullable_to_non_nullable
                      as String?,
            tours: freezed == tours
                ? _value.tours
                : tours // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$PackageSummaryImplCopyWith<$Res>
    implements $PackageSummaryCopyWith<$Res> {
  factory _$$PackageSummaryImplCopyWith(
    _$PackageSummaryImpl value,
    $Res Function(_$PackageSummaryImpl) then,
  ) = __$$PackageSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    @JsonKey(name: 'departure_date') String? departureDate,
    @JsonKey(name: 'return_date') String? returnDate,
    @JsonKey(name: 'tour_id') String? tourId,
    Map<String, dynamic>? tours,
  });
}

/// @nodoc
class __$$PackageSummaryImplCopyWithImpl<$Res>
    extends _$PackageSummaryCopyWithImpl<$Res, _$PackageSummaryImpl>
    implements _$$PackageSummaryImplCopyWith<$Res> {
  __$$PackageSummaryImplCopyWithImpl(
    _$PackageSummaryImpl _value,
    $Res Function(_$PackageSummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of PackageSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? departureDate = freezed,
    Object? returnDate = freezed,
    Object? tourId = freezed,
    Object? tours = freezed,
  }) {
    return _then(
      _$PackageSummaryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        departureDate: freezed == departureDate
            ? _value.departureDate
            : departureDate // ignore: cast_nullable_to_non_nullable
                  as String?,
        returnDate: freezed == returnDate
            ? _value.returnDate
            : returnDate // ignore: cast_nullable_to_non_nullable
                  as String?,
        tourId: freezed == tourId
            ? _value.tourId
            : tourId // ignore: cast_nullable_to_non_nullable
                  as String?,
        tours: freezed == tours
            ? _value._tours
            : tours // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$PackageSummaryImpl implements _PackageSummary {
  const _$PackageSummaryImpl({
    required this.id,
    required this.name,
    @JsonKey(name: 'departure_date') this.departureDate,
    @JsonKey(name: 'return_date') this.returnDate,
    @JsonKey(name: 'tour_id') this.tourId,
    final Map<String, dynamic>? tours,
  }) : _tours = tours;

  factory _$PackageSummaryImpl.fromJson(Map<String, dynamic> json) =>
      _$$PackageSummaryImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  @JsonKey(name: 'departure_date')
  final String? departureDate;
  @override
  @JsonKey(name: 'return_date')
  final String? returnDate;
  @override
  @JsonKey(name: 'tour_id')
  final String? tourId;
  final Map<String, dynamic>? _tours;
  @override
  Map<String, dynamic>? get tours {
    final value = _tours;
    if (value == null) return null;
    if (_tours is EqualUnmodifiableMapView) return _tours;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  String toString() {
    return 'PackageSummary(id: $id, name: $name, departureDate: $departureDate, returnDate: $returnDate, tourId: $tourId, tours: $tours)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$PackageSummaryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.departureDate, departureDate) ||
                other.departureDate == departureDate) &&
            (identical(other.returnDate, returnDate) ||
                other.returnDate == returnDate) &&
            (identical(other.tourId, tourId) || other.tourId == tourId) &&
            const DeepCollectionEquality().equals(other._tours, _tours));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    departureDate,
    returnDate,
    tourId,
    const DeepCollectionEquality().hash(_tours),
  );

  /// Create a copy of PackageSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$PackageSummaryImplCopyWith<_$PackageSummaryImpl> get copyWith =>
      __$$PackageSummaryImplCopyWithImpl<_$PackageSummaryImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$PackageSummaryImplToJson(this);
  }
}

abstract class _PackageSummary implements PackageSummary {
  const factory _PackageSummary({
    required final String id,
    required final String name,
    @JsonKey(name: 'departure_date') final String? departureDate,
    @JsonKey(name: 'return_date') final String? returnDate,
    @JsonKey(name: 'tour_id') final String? tourId,
    final Map<String, dynamic>? tours,
  }) = _$PackageSummaryImpl;

  factory _PackageSummary.fromJson(Map<String, dynamic> json) =
      _$PackageSummaryImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  @JsonKey(name: 'departure_date')
  String? get departureDate;
  @override
  @JsonKey(name: 'return_date')
  String? get returnDate;
  @override
  @JsonKey(name: 'tour_id')
  String? get tourId;
  @override
  Map<String, dynamic>? get tours;

  /// Create a copy of PackageSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$PackageSummaryImplCopyWith<_$PackageSummaryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

Booking _$BookingFromJson(Map<String, dynamic> json) {
  return _Booking.fromJson(json);
}

/// @nodoc
mixin _$Booking {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'booking_code')
  String get bookingCode => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  @JsonKey(name: 'total_price')
  double get totalPrice => throw _privateConstructorUsedError;
  @JsonKey(name: 'package_id')
  String? get packageId => throw _privateConstructorUsedError;
  @JsonKey(name: 'packages')
  PackageSummary? get package => throw _privateConstructorUsedError;
  List<Payment>? get payments => throw _privateConstructorUsedError;
  List<Traveler>? get travelers => throw _privateConstructorUsedError;
  @JsonKey(name: 'is_walk_in')
  bool? get isWalkIn => throw _privateConstructorUsedError;
  @JsonKey(name: 'created_at')
  String? get createdAt => throw _privateConstructorUsedError;
  @JsonKey(name: 'notes')
  String? get notes => throw _privateConstructorUsedError;

  /// Serializes this Booking to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Booking
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $BookingCopyWith<Booking> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $BookingCopyWith<$Res> {
  factory $BookingCopyWith(Booking value, $Res Function(Booking) then) =
      _$BookingCopyWithImpl<$Res, Booking>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'booking_code') String bookingCode,
    String status,
    @JsonKey(name: 'total_price') double totalPrice,
    @JsonKey(name: 'package_id') String? packageId,
    @JsonKey(name: 'packages') PackageSummary? package,
    List<Payment>? payments,
    List<Traveler>? travelers,
    @JsonKey(name: 'is_walk_in') bool? isWalkIn,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'notes') String? notes,
  });

  $PackageSummaryCopyWith<$Res>? get package;
}

/// @nodoc
class _$BookingCopyWithImpl<$Res, $Val extends Booking>
    implements $BookingCopyWith<$Res> {
  _$BookingCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Booking
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? bookingCode = null,
    Object? status = null,
    Object? totalPrice = null,
    Object? packageId = freezed,
    Object? package = freezed,
    Object? payments = freezed,
    Object? travelers = freezed,
    Object? isWalkIn = freezed,
    Object? createdAt = freezed,
    Object? notes = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            bookingCode: null == bookingCode
                ? _value.bookingCode
                : bookingCode // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            totalPrice: null == totalPrice
                ? _value.totalPrice
                : totalPrice // ignore: cast_nullable_to_non_nullable
                      as double,
            packageId: freezed == packageId
                ? _value.packageId
                : packageId // ignore: cast_nullable_to_non_nullable
                      as String?,
            package: freezed == package
                ? _value.package
                : package // ignore: cast_nullable_to_non_nullable
                      as PackageSummary?,
            payments: freezed == payments
                ? _value.payments
                : payments // ignore: cast_nullable_to_non_nullable
                      as List<Payment>?,
            travelers: freezed == travelers
                ? _value.travelers
                : travelers // ignore: cast_nullable_to_non_nullable
                      as List<Traveler>?,
            isWalkIn: freezed == isWalkIn
                ? _value.isWalkIn
                : isWalkIn // ignore: cast_nullable_to_non_nullable
                      as bool?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            notes: freezed == notes
                ? _value.notes
                : notes // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }

  /// Create a copy of Booking
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PackageSummaryCopyWith<$Res>? get package {
    if (_value.package == null) {
      return null;
    }

    return $PackageSummaryCopyWith<$Res>(_value.package!, (value) {
      return _then(_value.copyWith(package: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$BookingImplCopyWith<$Res> implements $BookingCopyWith<$Res> {
  factory _$$BookingImplCopyWith(
    _$BookingImpl value,
    $Res Function(_$BookingImpl) then,
  ) = __$$BookingImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'booking_code') String bookingCode,
    String status,
    @JsonKey(name: 'total_price') double totalPrice,
    @JsonKey(name: 'package_id') String? packageId,
    @JsonKey(name: 'packages') PackageSummary? package,
    List<Payment>? payments,
    List<Traveler>? travelers,
    @JsonKey(name: 'is_walk_in') bool? isWalkIn,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'notes') String? notes,
  });

  @override
  $PackageSummaryCopyWith<$Res>? get package;
}

/// @nodoc
class __$$BookingImplCopyWithImpl<$Res>
    extends _$BookingCopyWithImpl<$Res, _$BookingImpl>
    implements _$$BookingImplCopyWith<$Res> {
  __$$BookingImplCopyWithImpl(
    _$BookingImpl _value,
    $Res Function(_$BookingImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Booking
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? bookingCode = null,
    Object? status = null,
    Object? totalPrice = null,
    Object? packageId = freezed,
    Object? package = freezed,
    Object? payments = freezed,
    Object? travelers = freezed,
    Object? isWalkIn = freezed,
    Object? createdAt = freezed,
    Object? notes = freezed,
  }) {
    return _then(
      _$BookingImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingCode: null == bookingCode
            ? _value.bookingCode
            : bookingCode // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        totalPrice: null == totalPrice
            ? _value.totalPrice
            : totalPrice // ignore: cast_nullable_to_non_nullable
                  as double,
        packageId: freezed == packageId
            ? _value.packageId
            : packageId // ignore: cast_nullable_to_non_nullable
                  as String?,
        package: freezed == package
            ? _value.package
            : package // ignore: cast_nullable_to_non_nullable
                  as PackageSummary?,
        payments: freezed == payments
            ? _value._payments
            : payments // ignore: cast_nullable_to_non_nullable
                  as List<Payment>?,
        travelers: freezed == travelers
            ? _value._travelers
            : travelers // ignore: cast_nullable_to_non_nullable
                  as List<Traveler>?,
        isWalkIn: freezed == isWalkIn
            ? _value.isWalkIn
            : isWalkIn // ignore: cast_nullable_to_non_nullable
                  as bool?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        notes: freezed == notes
            ? _value.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$BookingImpl implements _Booking {
  const _$BookingImpl({
    required this.id,
    @JsonKey(name: 'booking_code') required this.bookingCode,
    required this.status,
    @JsonKey(name: 'total_price') required this.totalPrice,
    @JsonKey(name: 'package_id') this.packageId,
    @JsonKey(name: 'packages') this.package,
    final List<Payment>? payments,
    final List<Traveler>? travelers,
    @JsonKey(name: 'is_walk_in') this.isWalkIn,
    @JsonKey(name: 'created_at') this.createdAt,
    @JsonKey(name: 'notes') this.notes,
  }) : _payments = payments,
       _travelers = travelers;

  factory _$BookingImpl.fromJson(Map<String, dynamic> json) =>
      _$$BookingImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'booking_code')
  final String bookingCode;
  @override
  final String status;
  @override
  @JsonKey(name: 'total_price')
  final double totalPrice;
  @override
  @JsonKey(name: 'package_id')
  final String? packageId;
  @override
  @JsonKey(name: 'packages')
  final PackageSummary? package;
  final List<Payment>? _payments;
  @override
  List<Payment>? get payments {
    final value = _payments;
    if (value == null) return null;
    if (_payments is EqualUnmodifiableListView) return _payments;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  final List<Traveler>? _travelers;
  @override
  List<Traveler>? get travelers {
    final value = _travelers;
    if (value == null) return null;
    if (_travelers is EqualUnmodifiableListView) return _travelers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  @JsonKey(name: 'is_walk_in')
  final bool? isWalkIn;
  @override
  @JsonKey(name: 'created_at')
  final String? createdAt;
  @override
  @JsonKey(name: 'notes')
  final String? notes;

  @override
  String toString() {
    return 'Booking(id: $id, bookingCode: $bookingCode, status: $status, totalPrice: $totalPrice, packageId: $packageId, package: $package, payments: $payments, travelers: $travelers, isWalkIn: $isWalkIn, createdAt: $createdAt, notes: $notes)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BookingImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.bookingCode, bookingCode) ||
                other.bookingCode == bookingCode) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.totalPrice, totalPrice) ||
                other.totalPrice == totalPrice) &&
            (identical(other.packageId, packageId) ||
                other.packageId == packageId) &&
            (identical(other.package, package) || other.package == package) &&
            const DeepCollectionEquality().equals(other._payments, _payments) &&
            const DeepCollectionEquality().equals(
              other._travelers,
              _travelers,
            ) &&
            (identical(other.isWalkIn, isWalkIn) ||
                other.isWalkIn == isWalkIn) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.notes, notes) || other.notes == notes));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    bookingCode,
    status,
    totalPrice,
    packageId,
    package,
    const DeepCollectionEquality().hash(_payments),
    const DeepCollectionEquality().hash(_travelers),
    isWalkIn,
    createdAt,
    notes,
  );

  /// Create a copy of Booking
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BookingImplCopyWith<_$BookingImpl> get copyWith =>
      __$$BookingImplCopyWithImpl<_$BookingImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$BookingImplToJson(this);
  }
}

abstract class _Booking implements Booking {
  const factory _Booking({
    required final String id,
    @JsonKey(name: 'booking_code') required final String bookingCode,
    required final String status,
    @JsonKey(name: 'total_price') required final double totalPrice,
    @JsonKey(name: 'package_id') final String? packageId,
    @JsonKey(name: 'packages') final PackageSummary? package,
    final List<Payment>? payments,
    final List<Traveler>? travelers,
    @JsonKey(name: 'is_walk_in') final bool? isWalkIn,
    @JsonKey(name: 'created_at') final String? createdAt,
    @JsonKey(name: 'notes') final String? notes,
  }) = _$BookingImpl;

  factory _Booking.fromJson(Map<String, dynamic> json) = _$BookingImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'booking_code')
  String get bookingCode;
  @override
  String get status;
  @override
  @JsonKey(name: 'total_price')
  double get totalPrice;
  @override
  @JsonKey(name: 'package_id')
  String? get packageId;
  @override
  @JsonKey(name: 'packages')
  PackageSummary? get package;
  @override
  List<Payment>? get payments;
  @override
  List<Traveler>? get travelers;
  @override
  @JsonKey(name: 'is_walk_in')
  bool? get isWalkIn;
  @override
  @JsonKey(name: 'created_at')
  String? get createdAt;
  @override
  @JsonKey(name: 'notes')
  String? get notes;

  /// Create a copy of Booking
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BookingImplCopyWith<_$BookingImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'review.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Review _$ReviewFromJson(Map<String, dynamic> json) {
  return _Review.fromJson(json);
}

/// @nodoc
mixin _$Review {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'booking_id')
  String? get bookingId => throw _privateConstructorUsedError;
  @JsonKey(name: 'tour_id')
  String? get tourId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  @JsonKey(name: 'avatar_url')
  String? get avatarUrl => throw _privateConstructorUsedError;
  @JsonKey(name: 'trip_name')
  String? get tripName => throw _privateConstructorUsedError;
  String get body => throw _privateConstructorUsedError;
  int? get rating => throw _privateConstructorUsedError;
  @JsonKey(name: 'photo_urls')
  List<String>? get photoUrls => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  String get source => throw _privateConstructorUsedError;
  @JsonKey(name: 'is_active')
  bool get isActive => throw _privateConstructorUsedError;
  @JsonKey(name: 'review_token')
  String? get reviewToken => throw _privateConstructorUsedError;
  @JsonKey(name: 'sort_order')
  int? get sortOrder => throw _privateConstructorUsedError;
  @JsonKey(name: 'created_at')
  String? get createdAt => throw _privateConstructorUsedError;

  /// Serializes this Review to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Review
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ReviewCopyWith<Review> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ReviewCopyWith<$Res> {
  factory $ReviewCopyWith(Review value, $Res Function(Review) then) =
      _$ReviewCopyWithImpl<$Res, Review>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'booking_id') String? bookingId,
    @JsonKey(name: 'tour_id') String? tourId,
    String name,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @JsonKey(name: 'trip_name') String? tripName,
    String body,
    int? rating,
    @JsonKey(name: 'photo_urls') List<String>? photoUrls,
    String status,
    String source,
    @JsonKey(name: 'is_active') bool isActive,
    @JsonKey(name: 'review_token') String? reviewToken,
    @JsonKey(name: 'sort_order') int? sortOrder,
    @JsonKey(name: 'created_at') String? createdAt,
  });
}

/// @nodoc
class _$ReviewCopyWithImpl<$Res, $Val extends Review>
    implements $ReviewCopyWith<$Res> {
  _$ReviewCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Review
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? bookingId = freezed,
    Object? tourId = freezed,
    Object? name = null,
    Object? avatarUrl = freezed,
    Object? tripName = freezed,
    Object? body = null,
    Object? rating = freezed,
    Object? photoUrls = freezed,
    Object? status = null,
    Object? source = null,
    Object? isActive = null,
    Object? reviewToken = freezed,
    Object? sortOrder = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            bookingId: freezed == bookingId
                ? _value.bookingId
                : bookingId // ignore: cast_nullable_to_non_nullable
                      as String?,
            tourId: freezed == tourId
                ? _value.tourId
                : tourId // ignore: cast_nullable_to_non_nullable
                      as String?,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            avatarUrl: freezed == avatarUrl
                ? _value.avatarUrl
                : avatarUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            tripName: freezed == tripName
                ? _value.tripName
                : tripName // ignore: cast_nullable_to_non_nullable
                      as String?,
            body: null == body
                ? _value.body
                : body // ignore: cast_nullable_to_non_nullable
                      as String,
            rating: freezed == rating
                ? _value.rating
                : rating // ignore: cast_nullable_to_non_nullable
                      as int?,
            photoUrls: freezed == photoUrls
                ? _value.photoUrls
                : photoUrls // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            source: null == source
                ? _value.source
                : source // ignore: cast_nullable_to_non_nullable
                      as String,
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
            reviewToken: freezed == reviewToken
                ? _value.reviewToken
                : reviewToken // ignore: cast_nullable_to_non_nullable
                      as String?,
            sortOrder: freezed == sortOrder
                ? _value.sortOrder
                : sortOrder // ignore: cast_nullable_to_non_nullable
                      as int?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ReviewImplCopyWith<$Res> implements $ReviewCopyWith<$Res> {
  factory _$$ReviewImplCopyWith(
    _$ReviewImpl value,
    $Res Function(_$ReviewImpl) then,
  ) = __$$ReviewImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'booking_id') String? bookingId,
    @JsonKey(name: 'tour_id') String? tourId,
    String name,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @JsonKey(name: 'trip_name') String? tripName,
    String body,
    int? rating,
    @JsonKey(name: 'photo_urls') List<String>? photoUrls,
    String status,
    String source,
    @JsonKey(name: 'is_active') bool isActive,
    @JsonKey(name: 'review_token') String? reviewToken,
    @JsonKey(name: 'sort_order') int? sortOrder,
    @JsonKey(name: 'created_at') String? createdAt,
  });
}

/// @nodoc
class __$$ReviewImplCopyWithImpl<$Res>
    extends _$ReviewCopyWithImpl<$Res, _$ReviewImpl>
    implements _$$ReviewImplCopyWith<$Res> {
  __$$ReviewImplCopyWithImpl(
    _$ReviewImpl _value,
    $Res Function(_$ReviewImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Review
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? bookingId = freezed,
    Object? tourId = freezed,
    Object? name = null,
    Object? avatarUrl = freezed,
    Object? tripName = freezed,
    Object? body = null,
    Object? rating = freezed,
    Object? photoUrls = freezed,
    Object? status = null,
    Object? source = null,
    Object? isActive = null,
    Object? reviewToken = freezed,
    Object? sortOrder = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(
      _$ReviewImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingId: freezed == bookingId
            ? _value.bookingId
            : bookingId // ignore: cast_nullable_to_non_nullable
                  as String?,
        tourId: freezed == tourId
            ? _value.tourId
            : tourId // ignore: cast_nullable_to_non_nullable
                  as String?,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        avatarUrl: freezed == avatarUrl
            ? _value.avatarUrl
            : avatarUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        tripName: freezed == tripName
            ? _value.tripName
            : tripName // ignore: cast_nullable_to_non_nullable
                  as String?,
        body: null == body
            ? _value.body
            : body // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: freezed == rating
            ? _value.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as int?,
        photoUrls: freezed == photoUrls
            ? _value._photoUrls
            : photoUrls // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        source: null == source
            ? _value.source
            : source // ignore: cast_nullable_to_non_nullable
                  as String,
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
        reviewToken: freezed == reviewToken
            ? _value.reviewToken
            : reviewToken // ignore: cast_nullable_to_non_nullable
                  as String?,
        sortOrder: freezed == sortOrder
            ? _value.sortOrder
            : sortOrder // ignore: cast_nullable_to_non_nullable
                  as int?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ReviewImpl implements _Review {
  const _$ReviewImpl({
    required this.id,
    @JsonKey(name: 'booking_id') this.bookingId,
    @JsonKey(name: 'tour_id') this.tourId,
    required this.name,
    @JsonKey(name: 'avatar_url') this.avatarUrl,
    @JsonKey(name: 'trip_name') this.tripName,
    required this.body,
    this.rating,
    @JsonKey(name: 'photo_urls') final List<String>? photoUrls,
    required this.status,
    required this.source,
    @JsonKey(name: 'is_active') this.isActive = false,
    @JsonKey(name: 'review_token') this.reviewToken,
    @JsonKey(name: 'sort_order') this.sortOrder,
    @JsonKey(name: 'created_at') this.createdAt,
  }) : _photoUrls = photoUrls;

  factory _$ReviewImpl.fromJson(Map<String, dynamic> json) =>
      _$$ReviewImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'booking_id')
  final String? bookingId;
  @override
  @JsonKey(name: 'tour_id')
  final String? tourId;
  @override
  final String name;
  @override
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  @override
  @JsonKey(name: 'trip_name')
  final String? tripName;
  @override
  final String body;
  @override
  final int? rating;
  final List<String>? _photoUrls;
  @override
  @JsonKey(name: 'photo_urls')
  List<String>? get photoUrls {
    final value = _photoUrls;
    if (value == null) return null;
    if (_photoUrls is EqualUnmodifiableListView) return _photoUrls;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final String status;
  @override
  final String source;
  @override
  @JsonKey(name: 'is_active')
  final bool isActive;
  @override
  @JsonKey(name: 'review_token')
  final String? reviewToken;
  @override
  @JsonKey(name: 'sort_order')
  final int? sortOrder;
  @override
  @JsonKey(name: 'created_at')
  final String? createdAt;

  @override
  String toString() {
    return 'Review(id: $id, bookingId: $bookingId, tourId: $tourId, name: $name, avatarUrl: $avatarUrl, tripName: $tripName, body: $body, rating: $rating, photoUrls: $photoUrls, status: $status, source: $source, isActive: $isActive, reviewToken: $reviewToken, sortOrder: $sortOrder, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ReviewImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.bookingId, bookingId) ||
                other.bookingId == bookingId) &&
            (identical(other.tourId, tourId) || other.tourId == tourId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl) &&
            (identical(other.tripName, tripName) ||
                other.tripName == tripName) &&
            (identical(other.body, body) || other.body == body) &&
            (identical(other.rating, rating) || other.rating == rating) &&
            const DeepCollectionEquality().equals(
              other._photoUrls,
              _photoUrls,
            ) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.source, source) || other.source == source) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.reviewToken, reviewToken) ||
                other.reviewToken == reviewToken) &&
            (identical(other.sortOrder, sortOrder) ||
                other.sortOrder == sortOrder) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    bookingId,
    tourId,
    name,
    avatarUrl,
    tripName,
    body,
    rating,
    const DeepCollectionEquality().hash(_photoUrls),
    status,
    source,
    isActive,
    reviewToken,
    sortOrder,
    createdAt,
  );

  /// Create a copy of Review
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ReviewImplCopyWith<_$ReviewImpl> get copyWith =>
      __$$ReviewImplCopyWithImpl<_$ReviewImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ReviewImplToJson(this);
  }
}

abstract class _Review implements Review {
  const factory _Review({
    required final String id,
    @JsonKey(name: 'booking_id') final String? bookingId,
    @JsonKey(name: 'tour_id') final String? tourId,
    required final String name,
    @JsonKey(name: 'avatar_url') final String? avatarUrl,
    @JsonKey(name: 'trip_name') final String? tripName,
    required final String body,
    final int? rating,
    @JsonKey(name: 'photo_urls') final List<String>? photoUrls,
    required final String status,
    required final String source,
    @JsonKey(name: 'is_active') final bool isActive,
    @JsonKey(name: 'review_token') final String? reviewToken,
    @JsonKey(name: 'sort_order') final int? sortOrder,
    @JsonKey(name: 'created_at') final String? createdAt,
  }) = _$ReviewImpl;

  factory _Review.fromJson(Map<String, dynamic> json) = _$ReviewImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'booking_id')
  String? get bookingId;
  @override
  @JsonKey(name: 'tour_id')
  String? get tourId;
  @override
  String get name;
  @override
  @JsonKey(name: 'avatar_url')
  String? get avatarUrl;
  @override
  @JsonKey(name: 'trip_name')
  String? get tripName;
  @override
  String get body;
  @override
  int? get rating;
  @override
  @JsonKey(name: 'photo_urls')
  List<String>? get photoUrls;
  @override
  String get status;
  @override
  String get source;
  @override
  @JsonKey(name: 'is_active')
  bool get isActive;
  @override
  @JsonKey(name: 'review_token')
  String? get reviewToken;
  @override
  @JsonKey(name: 'sort_order')
  int? get sortOrder;
  @override
  @JsonKey(name: 'created_at')
  String? get createdAt;

  /// Create a copy of Review
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ReviewImplCopyWith<_$ReviewImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

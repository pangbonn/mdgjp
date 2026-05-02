// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tour.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Tour _$TourFromJson(Map<String, dynamic> json) {
  return _Tour.fromJson(json);
}

/// @nodoc
mixin _$Tour {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'title_th')
  String get titleTh => throw _privateConstructorUsedError;
  @JsonKey(name: 'title_en')
  String? get titleEn => throw _privateConstructorUsedError;
  String get location => throw _privateConstructorUsedError;
  String get category => throw _privateConstructorUsedError;
  @JsonKey(name: 'duration_days')
  int get durationDays => throw _privateConstructorUsedError;
  @JsonKey(name: 'duration_nights')
  int get durationNights => throw _privateConstructorUsedError;
  @JsonKey(name: 'min_age')
  int? get minAge => throw _privateConstructorUsedError;
  @JsonKey(name: 'cover_image_url')
  String? get coverImageUrl => throw _privateConstructorUsedError;
  @JsonKey(name: 'gallery_urls')
  List<String>? get galleryUrls => throw _privateConstructorUsedError;
  @JsonKey(name: 'avg_rating')
  double? get avgRating => throw _privateConstructorUsedError;
  @JsonKey(name: 'review_count')
  int? get reviewCount => throw _privateConstructorUsedError;
  @JsonKey(name: 'booking_count')
  int? get bookingCount => throw _privateConstructorUsedError;
  @JsonKey(name: 'total_available_seats')
  int? get totalAvailableSeats => throw _privateConstructorUsedError;
  @JsonKey(name: 'min_price')
  double? get minPrice => throw _privateConstructorUsedError;
  @JsonKey(name: 'is_featured')
  bool? get isFeatured => throw _privateConstructorUsedError;
  @JsonKey(name: 'description_th')
  String? get descriptionTh => throw _privateConstructorUsedError;
  String? get highlights => throw _privateConstructorUsedError;

  /// Serializes this Tour to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Tour
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TourCopyWith<Tour> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TourCopyWith<$Res> {
  factory $TourCopyWith(Tour value, $Res Function(Tour) then) =
      _$TourCopyWithImpl<$Res, Tour>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'title_th') String titleTh,
    @JsonKey(name: 'title_en') String? titleEn,
    String location,
    String category,
    @JsonKey(name: 'duration_days') int durationDays,
    @JsonKey(name: 'duration_nights') int durationNights,
    @JsonKey(name: 'min_age') int? minAge,
    @JsonKey(name: 'cover_image_url') String? coverImageUrl,
    @JsonKey(name: 'gallery_urls') List<String>? galleryUrls,
    @JsonKey(name: 'avg_rating') double? avgRating,
    @JsonKey(name: 'review_count') int? reviewCount,
    @JsonKey(name: 'booking_count') int? bookingCount,
    @JsonKey(name: 'total_available_seats') int? totalAvailableSeats,
    @JsonKey(name: 'min_price') double? minPrice,
    @JsonKey(name: 'is_featured') bool? isFeatured,
    @JsonKey(name: 'description_th') String? descriptionTh,
    String? highlights,
  });
}

/// @nodoc
class _$TourCopyWithImpl<$Res, $Val extends Tour>
    implements $TourCopyWith<$Res> {
  _$TourCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Tour
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? titleTh = null,
    Object? titleEn = freezed,
    Object? location = null,
    Object? category = null,
    Object? durationDays = null,
    Object? durationNights = null,
    Object? minAge = freezed,
    Object? coverImageUrl = freezed,
    Object? galleryUrls = freezed,
    Object? avgRating = freezed,
    Object? reviewCount = freezed,
    Object? bookingCount = freezed,
    Object? totalAvailableSeats = freezed,
    Object? minPrice = freezed,
    Object? isFeatured = freezed,
    Object? descriptionTh = freezed,
    Object? highlights = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            titleTh: null == titleTh
                ? _value.titleTh
                : titleTh // ignore: cast_nullable_to_non_nullable
                      as String,
            titleEn: freezed == titleEn
                ? _value.titleEn
                : titleEn // ignore: cast_nullable_to_non_nullable
                      as String?,
            location: null == location
                ? _value.location
                : location // ignore: cast_nullable_to_non_nullable
                      as String,
            category: null == category
                ? _value.category
                : category // ignore: cast_nullable_to_non_nullable
                      as String,
            durationDays: null == durationDays
                ? _value.durationDays
                : durationDays // ignore: cast_nullable_to_non_nullable
                      as int,
            durationNights: null == durationNights
                ? _value.durationNights
                : durationNights // ignore: cast_nullable_to_non_nullable
                      as int,
            minAge: freezed == minAge
                ? _value.minAge
                : minAge // ignore: cast_nullable_to_non_nullable
                      as int?,
            coverImageUrl: freezed == coverImageUrl
                ? _value.coverImageUrl
                : coverImageUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            galleryUrls: freezed == galleryUrls
                ? _value.galleryUrls
                : galleryUrls // ignore: cast_nullable_to_non_nullable
                      as List<String>?,
            avgRating: freezed == avgRating
                ? _value.avgRating
                : avgRating // ignore: cast_nullable_to_non_nullable
                      as double?,
            reviewCount: freezed == reviewCount
                ? _value.reviewCount
                : reviewCount // ignore: cast_nullable_to_non_nullable
                      as int?,
            bookingCount: freezed == bookingCount
                ? _value.bookingCount
                : bookingCount // ignore: cast_nullable_to_non_nullable
                      as int?,
            totalAvailableSeats: freezed == totalAvailableSeats
                ? _value.totalAvailableSeats
                : totalAvailableSeats // ignore: cast_nullable_to_non_nullable
                      as int?,
            minPrice: freezed == minPrice
                ? _value.minPrice
                : minPrice // ignore: cast_nullable_to_non_nullable
                      as double?,
            isFeatured: freezed == isFeatured
                ? _value.isFeatured
                : isFeatured // ignore: cast_nullable_to_non_nullable
                      as bool?,
            descriptionTh: freezed == descriptionTh
                ? _value.descriptionTh
                : descriptionTh // ignore: cast_nullable_to_non_nullable
                      as String?,
            highlights: freezed == highlights
                ? _value.highlights
                : highlights // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TourImplCopyWith<$Res> implements $TourCopyWith<$Res> {
  factory _$$TourImplCopyWith(
    _$TourImpl value,
    $Res Function(_$TourImpl) then,
  ) = __$$TourImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'title_th') String titleTh,
    @JsonKey(name: 'title_en') String? titleEn,
    String location,
    String category,
    @JsonKey(name: 'duration_days') int durationDays,
    @JsonKey(name: 'duration_nights') int durationNights,
    @JsonKey(name: 'min_age') int? minAge,
    @JsonKey(name: 'cover_image_url') String? coverImageUrl,
    @JsonKey(name: 'gallery_urls') List<String>? galleryUrls,
    @JsonKey(name: 'avg_rating') double? avgRating,
    @JsonKey(name: 'review_count') int? reviewCount,
    @JsonKey(name: 'booking_count') int? bookingCount,
    @JsonKey(name: 'total_available_seats') int? totalAvailableSeats,
    @JsonKey(name: 'min_price') double? minPrice,
    @JsonKey(name: 'is_featured') bool? isFeatured,
    @JsonKey(name: 'description_th') String? descriptionTh,
    String? highlights,
  });
}

/// @nodoc
class __$$TourImplCopyWithImpl<$Res>
    extends _$TourCopyWithImpl<$Res, _$TourImpl>
    implements _$$TourImplCopyWith<$Res> {
  __$$TourImplCopyWithImpl(_$TourImpl _value, $Res Function(_$TourImpl) _then)
    : super(_value, _then);

  /// Create a copy of Tour
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? titleTh = null,
    Object? titleEn = freezed,
    Object? location = null,
    Object? category = null,
    Object? durationDays = null,
    Object? durationNights = null,
    Object? minAge = freezed,
    Object? coverImageUrl = freezed,
    Object? galleryUrls = freezed,
    Object? avgRating = freezed,
    Object? reviewCount = freezed,
    Object? bookingCount = freezed,
    Object? totalAvailableSeats = freezed,
    Object? minPrice = freezed,
    Object? isFeatured = freezed,
    Object? descriptionTh = freezed,
    Object? highlights = freezed,
  }) {
    return _then(
      _$TourImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        titleTh: null == titleTh
            ? _value.titleTh
            : titleTh // ignore: cast_nullable_to_non_nullable
                  as String,
        titleEn: freezed == titleEn
            ? _value.titleEn
            : titleEn // ignore: cast_nullable_to_non_nullable
                  as String?,
        location: null == location
            ? _value.location
            : location // ignore: cast_nullable_to_non_nullable
                  as String,
        category: null == category
            ? _value.category
            : category // ignore: cast_nullable_to_non_nullable
                  as String,
        durationDays: null == durationDays
            ? _value.durationDays
            : durationDays // ignore: cast_nullable_to_non_nullable
                  as int,
        durationNights: null == durationNights
            ? _value.durationNights
            : durationNights // ignore: cast_nullable_to_non_nullable
                  as int,
        minAge: freezed == minAge
            ? _value.minAge
            : minAge // ignore: cast_nullable_to_non_nullable
                  as int?,
        coverImageUrl: freezed == coverImageUrl
            ? _value.coverImageUrl
            : coverImageUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        galleryUrls: freezed == galleryUrls
            ? _value._galleryUrls
            : galleryUrls // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        avgRating: freezed == avgRating
            ? _value.avgRating
            : avgRating // ignore: cast_nullable_to_non_nullable
                  as double?,
        reviewCount: freezed == reviewCount
            ? _value.reviewCount
            : reviewCount // ignore: cast_nullable_to_non_nullable
                  as int?,
        bookingCount: freezed == bookingCount
            ? _value.bookingCount
            : bookingCount // ignore: cast_nullable_to_non_nullable
                  as int?,
        totalAvailableSeats: freezed == totalAvailableSeats
            ? _value.totalAvailableSeats
            : totalAvailableSeats // ignore: cast_nullable_to_non_nullable
                  as int?,
        minPrice: freezed == minPrice
            ? _value.minPrice
            : minPrice // ignore: cast_nullable_to_non_nullable
                  as double?,
        isFeatured: freezed == isFeatured
            ? _value.isFeatured
            : isFeatured // ignore: cast_nullable_to_non_nullable
                  as bool?,
        descriptionTh: freezed == descriptionTh
            ? _value.descriptionTh
            : descriptionTh // ignore: cast_nullable_to_non_nullable
                  as String?,
        highlights: freezed == highlights
            ? _value.highlights
            : highlights // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TourImpl implements _Tour {
  const _$TourImpl({
    required this.id,
    @JsonKey(name: 'title_th') required this.titleTh,
    @JsonKey(name: 'title_en') this.titleEn,
    required this.location,
    required this.category,
    @JsonKey(name: 'duration_days') required this.durationDays,
    @JsonKey(name: 'duration_nights') required this.durationNights,
    @JsonKey(name: 'min_age') this.minAge,
    @JsonKey(name: 'cover_image_url') this.coverImageUrl,
    @JsonKey(name: 'gallery_urls') final List<String>? galleryUrls,
    @JsonKey(name: 'avg_rating') this.avgRating,
    @JsonKey(name: 'review_count') this.reviewCount,
    @JsonKey(name: 'booking_count') this.bookingCount,
    @JsonKey(name: 'total_available_seats') this.totalAvailableSeats,
    @JsonKey(name: 'min_price') this.minPrice,
    @JsonKey(name: 'is_featured') this.isFeatured,
    @JsonKey(name: 'description_th') this.descriptionTh,
    this.highlights,
  }) : _galleryUrls = galleryUrls;

  factory _$TourImpl.fromJson(Map<String, dynamic> json) =>
      _$$TourImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'title_th')
  final String titleTh;
  @override
  @JsonKey(name: 'title_en')
  final String? titleEn;
  @override
  final String location;
  @override
  final String category;
  @override
  @JsonKey(name: 'duration_days')
  final int durationDays;
  @override
  @JsonKey(name: 'duration_nights')
  final int durationNights;
  @override
  @JsonKey(name: 'min_age')
  final int? minAge;
  @override
  @JsonKey(name: 'cover_image_url')
  final String? coverImageUrl;
  final List<String>? _galleryUrls;
  @override
  @JsonKey(name: 'gallery_urls')
  List<String>? get galleryUrls {
    final value = _galleryUrls;
    if (value == null) return null;
    if (_galleryUrls is EqualUnmodifiableListView) return _galleryUrls;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  @JsonKey(name: 'avg_rating')
  final double? avgRating;
  @override
  @JsonKey(name: 'review_count')
  final int? reviewCount;
  @override
  @JsonKey(name: 'booking_count')
  final int? bookingCount;
  @override
  @JsonKey(name: 'total_available_seats')
  final int? totalAvailableSeats;
  @override
  @JsonKey(name: 'min_price')
  final double? minPrice;
  @override
  @JsonKey(name: 'is_featured')
  final bool? isFeatured;
  @override
  @JsonKey(name: 'description_th')
  final String? descriptionTh;
  @override
  final String? highlights;

  @override
  String toString() {
    return 'Tour(id: $id, titleTh: $titleTh, titleEn: $titleEn, location: $location, category: $category, durationDays: $durationDays, durationNights: $durationNights, minAge: $minAge, coverImageUrl: $coverImageUrl, galleryUrls: $galleryUrls, avgRating: $avgRating, reviewCount: $reviewCount, bookingCount: $bookingCount, totalAvailableSeats: $totalAvailableSeats, minPrice: $minPrice, isFeatured: $isFeatured, descriptionTh: $descriptionTh, highlights: $highlights)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TourImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.titleTh, titleTh) || other.titleTh == titleTh) &&
            (identical(other.titleEn, titleEn) || other.titleEn == titleEn) &&
            (identical(other.location, location) ||
                other.location == location) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.durationDays, durationDays) ||
                other.durationDays == durationDays) &&
            (identical(other.durationNights, durationNights) ||
                other.durationNights == durationNights) &&
            (identical(other.minAge, minAge) || other.minAge == minAge) &&
            (identical(other.coverImageUrl, coverImageUrl) ||
                other.coverImageUrl == coverImageUrl) &&
            const DeepCollectionEquality().equals(
              other._galleryUrls,
              _galleryUrls,
            ) &&
            (identical(other.avgRating, avgRating) ||
                other.avgRating == avgRating) &&
            (identical(other.reviewCount, reviewCount) ||
                other.reviewCount == reviewCount) &&
            (identical(other.bookingCount, bookingCount) ||
                other.bookingCount == bookingCount) &&
            (identical(other.totalAvailableSeats, totalAvailableSeats) ||
                other.totalAvailableSeats == totalAvailableSeats) &&
            (identical(other.minPrice, minPrice) ||
                other.minPrice == minPrice) &&
            (identical(other.isFeatured, isFeatured) ||
                other.isFeatured == isFeatured) &&
            (identical(other.descriptionTh, descriptionTh) ||
                other.descriptionTh == descriptionTh) &&
            (identical(other.highlights, highlights) ||
                other.highlights == highlights));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    titleTh,
    titleEn,
    location,
    category,
    durationDays,
    durationNights,
    minAge,
    coverImageUrl,
    const DeepCollectionEquality().hash(_galleryUrls),
    avgRating,
    reviewCount,
    bookingCount,
    totalAvailableSeats,
    minPrice,
    isFeatured,
    descriptionTh,
    highlights,
  );

  /// Create a copy of Tour
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TourImplCopyWith<_$TourImpl> get copyWith =>
      __$$TourImplCopyWithImpl<_$TourImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TourImplToJson(this);
  }
}

abstract class _Tour implements Tour {
  const factory _Tour({
    required final String id,
    @JsonKey(name: 'title_th') required final String titleTh,
    @JsonKey(name: 'title_en') final String? titleEn,
    required final String location,
    required final String category,
    @JsonKey(name: 'duration_days') required final int durationDays,
    @JsonKey(name: 'duration_nights') required final int durationNights,
    @JsonKey(name: 'min_age') final int? minAge,
    @JsonKey(name: 'cover_image_url') final String? coverImageUrl,
    @JsonKey(name: 'gallery_urls') final List<String>? galleryUrls,
    @JsonKey(name: 'avg_rating') final double? avgRating,
    @JsonKey(name: 'review_count') final int? reviewCount,
    @JsonKey(name: 'booking_count') final int? bookingCount,
    @JsonKey(name: 'total_available_seats') final int? totalAvailableSeats,
    @JsonKey(name: 'min_price') final double? minPrice,
    @JsonKey(name: 'is_featured') final bool? isFeatured,
    @JsonKey(name: 'description_th') final String? descriptionTh,
    final String? highlights,
  }) = _$TourImpl;

  factory _Tour.fromJson(Map<String, dynamic> json) = _$TourImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'title_th')
  String get titleTh;
  @override
  @JsonKey(name: 'title_en')
  String? get titleEn;
  @override
  String get location;
  @override
  String get category;
  @override
  @JsonKey(name: 'duration_days')
  int get durationDays;
  @override
  @JsonKey(name: 'duration_nights')
  int get durationNights;
  @override
  @JsonKey(name: 'min_age')
  int? get minAge;
  @override
  @JsonKey(name: 'cover_image_url')
  String? get coverImageUrl;
  @override
  @JsonKey(name: 'gallery_urls')
  List<String>? get galleryUrls;
  @override
  @JsonKey(name: 'avg_rating')
  double? get avgRating;
  @override
  @JsonKey(name: 'review_count')
  int? get reviewCount;
  @override
  @JsonKey(name: 'booking_count')
  int? get bookingCount;
  @override
  @JsonKey(name: 'total_available_seats')
  int? get totalAvailableSeats;
  @override
  @JsonKey(name: 'min_price')
  double? get minPrice;
  @override
  @JsonKey(name: 'is_featured')
  bool? get isFeatured;
  @override
  @JsonKey(name: 'description_th')
  String? get descriptionTh;
  @override
  String? get highlights;

  /// Create a copy of Tour
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TourImplCopyWith<_$TourImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

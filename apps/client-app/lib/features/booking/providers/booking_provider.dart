import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../shared/models/package.dart';
import '../../../shared/models/traveler.dart';

// ── Booking Draft ─────────────────────────────────────────────
class BookingDraft {
  final String? packageId;
  final TourPackage? package;
  final int adultsCount;
  final int childrenCount;
  final List<Traveler> travelers;
  final String? couponCode;
  final double discount;
  final String? pickupPointId;
  final List<String> equipmentIds;

  const BookingDraft({
    this.packageId,
    this.package,
    this.adultsCount = 1,
    this.childrenCount = 0,
    this.travelers = const [],
    this.couponCode,
    this.discount = 0,
    this.pickupPointId,
    this.equipmentIds = const [],
  });

  double get subtotal {
    final adult  = (package?.priceAdult ?? 0) * adultsCount;
    final child_ = (package?.priceChild ?? (package?.priceAdult ?? 0) * 0.7) * childrenCount;
    return adult + child_;
  }

  double get total => subtotal - discount;

  BookingDraft copyWith({
    String? packageId,
    TourPackage? package,
    int? adultsCount,
    int? childrenCount,
    List<Traveler>? travelers,
    String? couponCode,
    double? discount,
    String? pickupPointId,
    List<String>? equipmentIds,
  }) => BookingDraft(
    packageId:     packageId     ?? this.packageId,
    package:       package       ?? this.package,
    adultsCount:   adultsCount   ?? this.adultsCount,
    childrenCount: childrenCount ?? this.childrenCount,
    travelers:     travelers     ?? this.travelers,
    couponCode:    couponCode    ?? this.couponCode,
    discount:      discount      ?? this.discount,
    pickupPointId: pickupPointId ?? this.pickupPointId,
    equipmentIds:  equipmentIds  ?? this.equipmentIds,
  );
}

class BookingNotifier extends StateNotifier<BookingDraft> {
  BookingNotifier() : super(const BookingDraft());

  void setPackage(TourPackage pkg) {
    state = state.copyWith(packageId: pkg.id, package: pkg);
  }

  void setSeats(int adults, int children) {
    state = state.copyWith(adultsCount: adults, childrenCount: children);
  }

  void setTravelers(List<Traveler> travelers) {
    state = state.copyWith(travelers: travelers);
  }

  void setPickup(String? pointId) {
    state = state.copyWith(pickupPointId: pointId);
  }

  void setEquipment(List<String> ids) {
    state = state.copyWith(equipmentIds: ids);
  }

  Future<bool> applyCoupon(String code) async {
    try {
      final data = await supabase
          .from('coupons')
          .select()
          .eq('code', code)
          .eq('is_active', true)
          .maybeSingle();
      if (data == null) return false;
      final discount = data['discount_type'] == 'percent'
          ? state.subtotal * (data['discount_value'] as num) / 100
          : (data['discount_value'] as num).toDouble();
      state = state.copyWith(couponCode: code, discount: discount);
      return true;
    } catch (_) { return false; }
  }

  void reset() {
    state = const BookingDraft();
  }

  Future<Map<String, String?>?> submitBooking() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null || state.packageId == null) return null;

      // Create booking
      final booking = await supabase.from('bookings').insert({
        'user_id':     user.id,
        'package_id':  state.packageId,
        'total_price': state.total,
        'status':      'pending',
        'coupon_code': state.couponCode,
        'discount':    state.discount,
      }).select('id, booking_code').single();

      // Insert travelers
      if (state.travelers.isNotEmpty) {
        await supabase.from('travelers').insert(
          state.travelers.map((t) => {
            'booking_id':    booking['id'],
            'first_name':    t.firstName,
            'last_name':     t.lastName,
            'phone':         t.phone,
            'is_lead':       t.isLead,
            'traveler_type': t.travelerType,
          }).toList(),
        );
      }

      return {
        'bookingId':   booking['id'] as String?,
        'bookingCode': booking['booking_code'] as String?,
      };
    } catch (_) { return null; }
  }
}

final bookingDraftProvider = StateNotifierProvider<BookingNotifier, BookingDraft>(
  (_) => BookingNotifier(),
);

// ── Package Detail (for booking start) ───────────────────────
final packageDetailProvider = FutureProvider.family<TourPackage?, String>((ref, id) async {
  final data = await supabase.from('packages').select().eq('id', id).maybeSingle();
  if (data == null) return null;
  return TourPackage.fromJson(data);
});

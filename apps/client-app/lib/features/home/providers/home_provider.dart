import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../shared/models/tour.dart';
import '../../../shared/models/review.dart';

// ── Popular Tours ─────────────────────────────────────────────
final popularToursProvider = FutureProvider<List<Tour>>((ref) async {
  final data = await supabase
      .from('v_tour_cards')
      .select()
      .eq('has_open_package', true)
      .order('booking_count', ascending: false)
      .limit(6);
  return (data as List).map((j) => Tour.fromJson(j)).toList();
});

// ── New Tours ─────────────────────────────────────────────────
final newToursProvider = FutureProvider<List<Tour>>((ref) async {
  final data = await supabase
      .from('v_tour_cards')
      .select()
      .eq('has_open_package', true)
      .order('created_at', ascending: false)
      .limit(4);
  return (data as List).map((j) => Tour.fromJson(j)).toList();
});

// ── Urgency Tours (ที่นั่งใกล้เต็ม ≤ 18) ──────────────────────
final urgencyToursProvider = FutureProvider<List<Tour>>((ref) async {
  final data = await supabase
      .from('v_tour_cards')
      .select()
      .eq('has_open_package', true)
      .lte('total_available_seats', 18)
      .gt('total_available_seats', 0)
      .order('total_available_seats')
      .limit(2);
  return (data as List).map((j) => Tour.fromJson(j)).toList();
});

// ── Upcoming Tours (packages เปิดจอง ออกเดินทางถัดไป) ─────────
final upcomingToursProvider =
    FutureProvider<List<UpcomingPackage>>((ref) async {
  final today = DateTime.now().toIso8601String().substring(0, 10);
  final data = await supabase
      .from('packages')
      .select(
          'id, name, departure_date, available_seats, status, tours(id, title_th, category)')
      .inFilter('status', ['tentative', 'open'])
      .gte('departure_date', today)
      .order('departure_date', ascending: true)
      .limit(3);
  return (data as List).map((j) => UpcomingPackage.fromJson(j)).toList();
});

// ── Home Reviews ──────────────────────────────────────────────
final homeReviewsProvider = FutureProvider<List<Review>>((ref) async {
  final data = await supabase
      .from('reviews')
      .select(
          'id, name, avatar_url, trip_name, body, photo_urls, rating, sort_order')
      .eq('is_active', true)
      .eq('status', 'approved')
      .order('sort_order')
      .limit(10);
  return (data as List).map((j) => Review.fromJson(j)).toList();
});

// ── Model: UpcomingPackage ─────────────────────────────────────
class UpcomingPackage {
  final String id;
  final String tourId;
  final String titleTh;
  final String category;
  final String departureDate;
  final int availableSeats;

  const UpcomingPackage({
    required this.id,
    required this.tourId,
    required this.titleTh,
    required this.category,
    required this.departureDate,
    required this.availableSeats,
  });

  factory UpcomingPackage.fromJson(Map<String, dynamic> j) {
    final tour = (j['tours'] as Map<String, dynamic>?) ?? {};
    return UpcomingPackage(
      id:             j['id']              as String? ?? '',
      tourId:         tour['id']           as String? ?? '',
      titleTh:        tour['title_th']     as String? ?? j['name'] as String? ?? '',
      category:       tour['category']     as String? ?? '',
      departureDate:  j['departure_date']  as String? ?? '',
      availableSeats: j['available_seats'] as int?    ?? 0,
    );
  }
}

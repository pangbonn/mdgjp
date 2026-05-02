import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../shared/models/booking.dart';

// ── My Bookings (realtime stream) ────────────────────────────
final myBookingsProvider = StreamProvider<List<Booking>>((ref) {
  final user = supabase.auth.currentUser;
  if (user == null) return const Stream.empty();
  return supabase
      .from('bookings')
      .stream(primaryKey: ['id'])
      .eq('user_id', user.id)
      .order('created_at', ascending: false)
      .map((list) => list.map((j) {
            // packages is a map inside the row when fetched via stream
            return Booking.fromJson(j);
          }).toList());
});

// ── Booking Detail ────────────────────────────────────────────
final bookingDetailProvider = FutureProvider.family<Booking?, String>((ref, id) async {
  final data = await supabase
      .from('bookings')
      .select('''
        id, booking_code, status, total_price, package_id, is_walk_in, created_at, notes,
        packages(id, name, departure_date, return_date, tour_id, tours(title_th)),
        payments(id, amount, payment_type, payment_method, slip_url, status, paid_at, created_at),
        travelers(id, first_name, last_name, phone, is_lead, traveler_type)
      ''')
      .eq('id', id)
      .maybeSingle();
  if (data == null) return null;
  return Booking.fromJson(data);
});

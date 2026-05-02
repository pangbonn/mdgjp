import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../shared/models/review.dart';

// ── Check if booking has review ────────────────────────────────
final myBookingReviewProvider = FutureProvider.family<Review?, String>((ref, bookingId) async {
  final data = await supabase
      .from('reviews')
      .select()
      .eq('booking_id', bookingId)
      .maybeSingle();
  if (data == null) return null;
  return Review.fromJson(data);
});

// ── Write Review State ─────────────────────────────────────────
class WriteReviewState {
  final bool isLoading;
  final bool isSuccess;
  final String? error;

  const WriteReviewState({this.isLoading = false, this.isSuccess = false, this.error});

  WriteReviewState copyWith({bool? isLoading, bool? isSuccess, String? error}) => WriteReviewState(
    isLoading: isLoading ?? this.isLoading,
    isSuccess: isSuccess ?? this.isSuccess,
    error: error ?? this.error,
  );
}

class WriteReviewNotifier extends StateNotifier<WriteReviewState> {
  WriteReviewNotifier() : super(const WriteReviewState());

  Future<void> submit({
    required String bookingId,
    required String tourId,
    required String tripName,
    required String name,
    required String body,
    required int rating,
    String? existingReviewId,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        state = state.copyWith(isLoading: false, error: 'กรุณาเข้าสู่ระบบก่อน');
        return;
      }

      if (existingReviewId != null) {
        await supabase.from('reviews').update({
          'name': name,
          'body': body,
          'rating': rating,
          'status': 'pending',
          'trip_name': tripName,
        }).eq('id', existingReviewId);
      } else {
        await supabase.from('reviews').insert({
          'booking_id': bookingId,
          'tour_id': tourId,
          'user_id': user.id,
          'name': name,
          'body': body,
          'rating': rating,
          'trip_name': tripName,
          'status': 'pending',
          'source': 'customer',
          'is_active': false,
        });
      }

      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final writeReviewProvider = StateNotifierProvider.autoDispose<WriteReviewNotifier, WriteReviewState>(
  (_) => WriteReviewNotifier(),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../shared/models/tour.dart';
import '../../../shared/models/review.dart';
import '../../../shared/models/package.dart';

// ── Tour List (with filter/search) ────────────────────────────
class TourFilter {
  final String? category;
  final String? search;
  final String sortBy;   // 'popular' | 'price_asc' | 'price_desc' | 'newest'

  const TourFilter({this.category, this.search, this.sortBy = 'popular'});

  TourFilter copyWith({String? category, String? search, String? sortBy}) => TourFilter(
    category: category ?? this.category,
    search: search ?? this.search,
    sortBy: sortBy ?? this.sortBy,
  );
}

class TourListNotifier extends StateNotifier<AsyncValue<List<Tour>>> {
  TourListNotifier() : super(const AsyncValue.loading()) {
    fetch();
  }

  TourFilter _filter = const TourFilter();
  TourFilter get filter => _filter;

  Future<void> fetch() async {
    state = const AsyncValue.loading();
    try {
      var query = supabase.from('v_tour_cards').select();

      if (_filter.category != null) {
        query = query.eq('category', _filter.category!);
      }
      if (_filter.search != null && _filter.search!.isNotEmpty) {
        query = query.ilike('title_th', '%${_filter.search}%');
      }

      final data = await switch (_filter.sortBy) {
        'price_asc'  => query.order('min_price', ascending: true),
        'price_desc' => query.order('min_price', ascending: false),
        'newest'     => query.order('created_at', ascending: false),
        _            => query.order('booking_count', ascending: false),
      };

      state = AsyncValue.data((data as List).map((j) => Tour.fromJson(j)).toList());
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  void applyFilter(TourFilter filter) {
    _filter = filter;
    fetch();
  }
}

final tourListProvider = StateNotifierProvider<TourListNotifier, AsyncValue<List<Tour>>>(
  (_) => TourListNotifier(),
);

// ── Tour Detail ───────────────────────────────────────────────
final tourDetailProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, id) async {
  final data = await supabase
      .from('tours')
      .select('*, packages(*)')
      .eq('id', id)
      .single();
  return data;
});

// ── Tour Reviews ──────────────────────────────────────────────
final tourReviewsProvider = FutureProvider.family<List<Review>, String>((ref, tourId) async {
  final data = await supabase
      .from('reviews')
      .select('id, name, avatar_url, trip_name, body, photo_urls, rating, created_at')
      .eq('tour_id', tourId)
      .eq('is_active', true)
      .order('created_at', ascending: false)
      .limit(20);
  return (data as List).map((j) => Review.fromJson(j)).toList();
});

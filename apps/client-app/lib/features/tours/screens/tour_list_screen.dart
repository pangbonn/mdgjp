import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/widgets/loading_spinner.dart';
import '../providers/tours_provider.dart';
import '../widgets/tour_card.dart';

class TourListScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  const TourListScreen({super.key, this.initialCategory});

  @override
  ConsumerState<TourListScreen> createState() => _TourListScreenState();
}

class _TourListScreenState extends ConsumerState<TourListScreen> {
  final _searchCtrl = TextEditingController();
  String? _selectedCategory;

  static const _categories = ['ทั้งหมด', 'เดินป่า', 'ดำน้ำ', 'แคมปิ้ง', 'ผจญภัย', 'ทะเล', 'ธรรมชาติ'];
  static const _sorts = {'popular': 'ยอดนิยม', 'newest': 'ใหม่สุด', 'price_asc': 'ราคาต่ำ→สูง', 'price_desc': 'ราคาสูง→ต่ำ'};

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    if (_selectedCategory != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(tourListProvider.notifier).applyFilter(
          TourFilter(category: _selectedCategory),
        );
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final toursAsync = ref.watch(tourListProvider);
    final notifier = ref.read(tourListProvider.notifier);
    final filter = notifier.filter;

    return Scaffold(
      appBar: AppBar(
        title: const Text('รายการทัวร์'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'ค้นหาทัวร์...',
                prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.slate400),
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.full), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.full), borderSide: BorderSide.none),
              ),
              onSubmitted: (v) => notifier.applyFilter(filter.copyWith(search: v.isEmpty ? null : v)),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Category filter chips
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 6),
              itemCount: _categories.length,
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final isAll = cat == 'ทั้งหมด';
                final isSelected = isAll ? filter.category == null : filter.category == cat;
                return GestureDetector(
                  onTap: () => notifier.applyFilter(filter.copyWith(category: isAll ? null : cat)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(color: isSelected ? AppColors.primary : AppColors.slate200),
                    ),
                    child: Text(cat, style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.slate600,
                    )),
                  ),
                );
              },
            ),
          ),

          // Sort row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 4),
            child: Row(
              children: [
                Text('เรียงตาม: ', style: AppTextStyles.caption),
                ..._sorts.entries.map((e) => GestureDetector(
                  onTap: () => notifier.applyFilter(filter.copyWith(sortBy: e.key)),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: filter.sortBy == e.key ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(color: filter.sortBy == e.key ? AppColors.primary : Colors.transparent),
                    ),
                    child: Text(e.value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: filter.sortBy == e.key ? AppColors.primary : AppColors.slate500)),
                  ),
                )),
              ],
            ),
          ),

          // Tour list
          Expanded(
            child: toursAsync.when(
              loading: () => const LoadingSpinner(message: 'กำลังโหลดทัวร์...'),
              error: (e, _) => Center(child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: AppColors.slate300),
                  const SizedBox(height: 12),
                  Text('เกิดข้อผิดพลาด', style: AppTextStyles.body),
                  TextButton(onPressed: notifier.fetch, child: const Text('ลองใหม่')),
                ],
              )),
              data: (tours) {
                if (tours.isEmpty) {
                  return Center(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🔍', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      Text('ไม่พบทัวร์ที่ค้นหา', style: AppTextStyles.body),
                    ],
                  ));
                }
                return RefreshIndicator(
                  onRefresh: notifier.fetch,
                  color: AppColors.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 80),
                    itemCount: tours.length,
                    itemBuilder: (_, i) => TourListCard(tour: tours[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
    );
  }
}

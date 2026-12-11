import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/service_category_model.dart';
import '../../../../models/service_model.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/service_icon.dart';
import '../../../../widgets/shimmer_loading.dart';
import '../../../../widgets/vista_ui.dart';
import '../providers/local_favorites_provider.dart';
import '../providers/services_provider.dart';

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(servicesProvider);
    final controller = ref.read(servicesProvider.notifier);
    final favoritesState = ref.watch(localFavoritesProvider);

    final bottomPad = MediaQuery.of(context).padding.bottom + 104;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeaderAndSearch(context, favoritesState),
            if (state.isLoading)
              Expanded(child: _buildShimmerSkeleton())
            else if (state.error != null)
              Expanded(
                child: VistaEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'خطا در دریافت خدمات',
                  subtitle: state.error!,
                  accentColor: AppTheme.errorColor,
                  actionLabel: 'تلاش مجدد',
                  onAction: controller.loadData,
                ),
              )
            else ...[
              _buildCategoryTabs(
                context,
                state.categories,
                state.selectedCategoryId ?? 'all',
                controller,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.snappPrimary,
                  onRefresh: controller.loadData,
                  child: _buildBody(
                    context,
                    state,
                    controller,
                    favoritesState,
                    bottomPad,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderAndSearch(
    BuildContext context,
    LocalFavoritesState favoritesState,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'خدمات ویستانت',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(context),
                  fontFamily: AppTheme.persianFont,
                ),
              ),
              const Spacer(),
              ScaleOnTap(
                onTap: () => setState(() => _favoritesOnly = !_favoritesOnly),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _favoritesOnly
                        ? AppTheme.accentRose.withValues(alpha: 0.14)
                        : AppTheme.surfaceCard(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _favoritesOnly
                          ? AppTheme.accentRose.withValues(alpha: 0.5)
                          : AppTheme.borderSubtle(context),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _favoritesOnly
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 16,
                        color: _favoritesOnly
                            ? AppTheme.accentRose
                            : AppTheme.textSecondary(context),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'علاقه‌مندی‌ها',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: _favoritesOnly
                              ? AppTheme.accentRose
                              : AppTheme.textSecondary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'جستجو در بین همه خدمات...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppTheme.snappPrimary,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs(
    BuildContext context,
    List<ServiceCategory> categories,
    String selectedId,
    ServicesController controller,
  ) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length + 1,
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final category = isAll ? null : categories[index - 1];
          final id = isAll ? 'all' : category!.id;
          final isSelected = selectedId == id;
          final title = isAll ? 'همه دسته‌ها' : category!.title;
          final accent = isAll
              ? AppTheme.snappPrimary
              : AppTheme.categoryAccent(index - 1, title);

          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: GestureDetector(
              onTap: () => controller.selectCategory(id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? accent : AppTheme.surfaceCard(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? accent : AppTheme.borderSubtle(context),
                  ),
                ),
                child: Center(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : AppTheme.textPrimary(context),
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      fontFamily: AppTheme.persianFont,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ServicesState state,
    ServicesController controller,
    LocalFavoritesState favoritesState,
    double bottomPad,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    final isGroupedView =
        (state.selectedCategoryId == null || state.selectedCategoryId == 'all') &&
            q.isEmpty &&
            !_favoritesOnly &&
            state.categories.isNotEmpty;

    if (isGroupedView) {
      return _buildGroupedByCategory(
        context,
        state,
        controller,
        favoritesState,
        bottomPad,
      );
    }

    var list = state.filteredServices;
    if (_favoritesOnly) {
      list = list.where((s) => favoritesState.isFavorite(s.id)).toList();
    }
    if (q.isNotEmpty) {
      list = list
          .where(
            (s) =>
                s.title.toLowerCase().contains(q) ||
                s.description.toLowerCase().contains(q),
          )
          .toList();
    }

    if (list.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.45,
            child: VistaEmptyState(
              icon: _favoritesOnly
                  ? Icons.favorite_border_rounded
                  : Icons.search_off_rounded,
              title: _favoritesOnly
                  ? 'هنوز خدمتی را نشان نکرده‌اید'
                  : 'هیچ خدمتی یافت نشد',
              subtitle: _favoritesOnly
                  ? 'برای افزودن به علاقه‌مندی‌ها روی هر کارت خدمت نگه دارید.'
                  : 'عبارت جستجو یا فیلتر دسته‌بندی را تغییر دهید.',
              actionLabel: 'نمایش همه خدمات',
              onAction: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                  _favoritesOnly = false;
                });
                controller.selectCategory('all');
              },
            ),
          ),
        ],
      );
    }

    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.72,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final service = list[index];
        final accent = AppTheme.categoryAccent(index, service.title);
        return _ServiceCard(
          service: service,
          accent: accent,
          isFavorite: favoritesState.isFavorite(service.id),
          onTap: () => Navigator.pushNamed(
            context,
            '/service-form',
            arguments: service,
          ),
          onToggleFavorite: () => _toggleFavorite(service),
        );
      },
    );
  }

  Widget _buildGroupedByCategory(
    BuildContext context,
    ServicesState state,
    ServicesController controller,
    LocalFavoritesState favoritesState,
    double bottomPad,
  ) {
    final sections = <Widget>[];
    for (var i = 0; i < state.categories.length; i++) {
      final cat = state.categories[i];
      final catServices =
          state.allServices.where((s) => s.categoryId == cat.id).toList();
      if (catServices.isEmpty) continue;
      final accent = AppTheme.categoryAccent(i, cat.title);

      sections.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: VistaSectionHeader(
                  title: cat.title,
                  subtitle:
                      '${PersianUtils.toPersianDigits('${catServices.length}')} خدمت فعال',
                  icon: Icons.folder_copy_rounded,
                  accentColor: accent,
                  actionLabel: 'مشاهده همه',
                  onAction: () => controller.selectCategory(cat.id),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 158,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: catServices.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (ctx, idx) {
                    final service = catServices[idx];
                    return SizedBox(
                      width: 122,
                      child: _ServiceCard(
                        service: service,
                        accent: accent,
                        isFavorite: favoritesState.isFavorite(service.id),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/service-form',
                          arguments: service,
                        ),
                        onToggleFavorite: () => _toggleFavorite(service),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Also show uncategorized services if any
    final categoryIds = state.categories.map((c) => c.id).toSet();
    final uncategorized = state.allServices
        .where((s) => s.categoryId == null || !categoryIds.contains(s.categoryId))
        .toList();
    if (uncategorized.isNotEmpty) {
      sections.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const VistaSectionHeader(
                title: 'سایر خدمات',
                icon: Icons.apps_rounded,
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: uncategorized.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.72,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (_, idx) {
                  final service = uncategorized[idx];
                  return _ServiceCard(
                    service: service,
                    accent: AppTheme.snappPrimary,
                    isFavorite: favoritesState.isFavorite(service.id),
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/service-form',
                      arguments: service,
                    ),
                    onToggleFavorite: () => _toggleFavorite(service),
                  );
                },
              ),
            ],
          ),
        ),
      );
    }

    if (sections.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          VistaEmptyState(
            icon: Icons.grid_view_rounded,
            title: 'هنوز خدمتی ثبت نشده است',
            subtitle: 'برای بروزرسانی صفحه را به پایین بکشید.',
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.only(top: 8, bottom: bottomPad),
      children: sections,
    );
  }

  Future<void> _toggleFavorite(Service service) async {
    final isNowFavorite = await ref
        .read(localFavoritesProvider.notifier)
        .toggleFavorite(service.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isNowFavorite
              ? '«${service.title}» به علاقه‌مندی‌ها اضافه شد'
              : 'از علاقه‌مندی‌ها حذف شد',
        ),
        duration: const Duration(seconds: 1),
        backgroundColor:
            isNowFavorite ? AppTheme.snappPrimary : AppTheme.snappGray,
      ),
    );
  }

  Widget _buildShimmerSkeleton() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, __) => const ShimmerLoading.rectangular(
              height: 40,
              width: 96,
              shapeBorder: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 9,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.74,
          ),
          itemBuilder: (_, __) => const ShimmerLoading.rectangular(
            height: 130,
            shapeBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
            ),
          ),
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final Service service;
  final Color accent;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  const _ServiceCard({
    required this.service,
    required this.accent,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final metaText = service.isPaidService && service.effectiveCost > 0
        ? PersianUtils.formatToman(service.effectiveCost)
        : '${PersianUtils.toPersianDigits('${service.processingTimeDays}')} روز کاری';

    return ScaleOnTap(
      onTap: onTap,
      onLongPress: onToggleFavorite,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderSubtle(context)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ServiceIcon(
                  imageUrl: service.imageUrl,
                  iconName: service.icon,
                  iconColor: accent,
                  containerSize: 58,
                  size: 27,
                  borderRadius: 16,
                ),
                const SizedBox(height: 6),
                Text(
                  service.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSubtle(context),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    metaText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: -4,
              right: -4,
              child: GestureDetector(
                onTap: onToggleFavorite,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceCard(context),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.borderSubtle(context)),
                  ),
                  child: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFavorite
                        ? AppTheme.accentRose
                        : AppTheme.textSecondary(context),
                    size: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

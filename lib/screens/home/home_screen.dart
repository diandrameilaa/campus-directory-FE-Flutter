import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/places_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/widgets.dart';
import '../../theme/app_theme.dart';
import '../detail/detail_screen.dart';
import '../map/map_screen.dart';
import '../search/search_screen.dart';
import '../favorites/favorites_screen.dart';
import '../auth/auth_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PlacesProvider>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          _PlaceListTab(onSearchTap: () => setState(() => _tab = 2)),
          const MapScreen(),
          const SearchScreen(),
          const FavoritesScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            backgroundColor: Colors.white,
            elevation: 0,
            height: 65,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map_rounded),
                label: 'Peta',
              ),
              NavigationDestination(
                icon: Icon(Icons.search_rounded),
                selectedIcon: Icon(Icons.search_rounded),
                label: 'Cari',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_border_rounded),
                selectedIcon: Icon(Icons.favorite_rounded),
                label: 'Favorit',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Place List Tab ───────────────────────────────────────────
class _PlaceListTab extends StatelessWidget {
  final VoidCallback onSearchTap;
  const _PlaceListTab({required this.onSearchTap});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlacesProvider>(builder: (context, prov, _) {
      return CustomScrollView(
        slivers: [
          // App Bar with beautiful diagonal gradient
          SliverAppBar(
            floating: true,
            pinned: true,
            expandedHeight: 150,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primary, AppTheme.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.only(left: 20, top: 52),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Campus Directory',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Temukan fasilitas & layanan terbaik di kampusmu',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(54),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: GestureDetector(
                  onTap: onSearchTap,
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: AppTheme.primary, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          'Cari kafe, ATM, kantin...',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              if (prov.userPos != null)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.gps_fixed_rounded,
                      color: Colors.greenAccent,
                      size: 16,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  icon: const Icon(Icons.account_circle_outlined, color: Colors.white, size: 26),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  ),
                ),
              ),
            ],
          ),

          // GPS banner
          if (prov.userPos == null && !prov.gpsLoading)
            SliverToBoxAdapter(
              child: GpsBanner(
                onActivate: () => prov.fetchUserLocation(),
              ),
            ),

          // GPS loading indicator
          if (prov.gpsLoading)
            SliverToBoxAdapter(
              child: Container(
                color: AppTheme.primary.withValues(alpha: 0.05),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Mengambil lokasi GPS...',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textDark),
                    ),
                  ],
                ),
              ),
            ),

          // Category filter chips header title
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: const [
                  Text(
                    'Kategori Fasilitas',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Category filter chips scroll list
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                children: [
                  // "Semua" chip
                  GestureDetector(
                    onTap: () => prov.selectCategory(null),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: prov.selectedCategoryId == null
                            ? const LinearGradient(
                                colors: [AppTheme.primary, Color(0xFF4F46E5)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: prov.selectedCategoryId == null ? null : Colors.white,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: prov.selectedCategoryId == null ? AppTheme.primary : Colors.grey.shade200,
                          width: prov.selectedCategoryId == null ? 1.5 : 1,
                        ),
                        boxShadow: prov.selectedCategoryId == null
                            ? [
                                BoxShadow(
                                  color: AppTheme.primary.withValues(alpha: 0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                )
                              ]
                            : [],
                      ),
                      child: Center(
                        child: Text(
                          'Semua',
                          style: TextStyle(
                            color: prov.selectedCategoryId == null ? Colors.white : AppTheme.textDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  ...prov.categories.map(
                    (cat) => CategoryChip(
                      category: cat,
                      selected: prov.selectedCategoryId == cat.id,
                      onTap: () => prov.selectCategory(cat.id),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Section header listing count
          if (!prov.loading && prov.places.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${prov.places.length} Tempat Ditemukan',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: AppTheme.textDark,
                      ),
                    ),
                    if (prov.userPos != null)
                      Row(
                        children: const [
                          Icon(Icons.sort_rounded, size: 14, color: AppTheme.primary),
                          SizedBox(width: 4),
                          Text(
                            'Terdekat dahulu',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

          // Main list items content
          if (prov.loading)
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => const PlaceCardShimmer(),
                childCount: 6,
              ),
            )
          else if (prov.error != null)
            SliverFillRemaining(
              child: ErrorView(
                message: prov.error!,
                onRetry: prov.fetchPlaces,
              ),
            )
          else if (prov.places.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.05),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.location_off_rounded,
                        size: 48,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Tidak ada tempat ditemukan.',
                      style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final place = prov.places[i];
                  return PlaceCard(
                    place: place,
                    isFavorite: prov.isFavorite(place.id),
                    onFavoriteTap: () {
                      if (!context.read<AuthProvider>().isLoggedIn) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Silakan login terlebih dahulu untuk menyimpan favorit.'),
                          ),
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AuthScreen()),
                        );
                      } else {
                        prov.toggleFavorite(place.id);
                      }
                    },
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailScreen(placeId: place.id),
                      ),
                    ),
                  );
                },
                childCount: prov.places.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      );
    });
  }
}

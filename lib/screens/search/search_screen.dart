// ─── Search Screen ────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/places_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/widgets.dart';
import '../../theme/app_theme.dart';
import '../detail/detail_screen.dart';
import '../auth/auth_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl     = TextEditingController();
  bool _hasSearched = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _search(String query) {
    if (query.trim().isEmpty) return;
    setState(() => _hasSearched = true);
    context.read<PlacesProvider>().setSearch(query.trim());
  }

  void _clear() {
    _ctrl.clear();
    setState(() => _hasSearched = false);
    context.read<PlacesProvider>().clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PlacesProvider>(builder: (context, prov, _) {
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Container(
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              controller: _ctrl,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Cari kafe, ATM, kantin...',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 13, fontWeight: FontWeight.w500),
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.white70, size: 18),
              ),
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
              cursorColor: Colors.white,
            ),
          ),
          actions: [
            if (_hasSearched)
              IconButton(
                icon: const Icon(Icons.clear_rounded),
                onPressed: _clear,
              ),
          ],
        ),
        body: !_hasSearched
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Illustration & Hint
                    Center(
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.accent.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.search_rounded,
                              size: 48,
                              color: AppTheme.accent,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Mau cari apa hari ini?',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Ketik nama tempat, kategori, atau fasilitas di sekitar kampus.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textLight, fontSize: 12, fontWeight: FontWeight.w500, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Popular Searches
                    const Text(
                      'Pencarian Populer',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        'Kafe Literasi',
                        'Kantin Pusat',
                        'ATM BNI',
                        'Fotokopi Berkah',
                        'Kos Putri Melati',
                        'Perpustakaan Pusat',
                      ].map((term) => ActionChip(
                        label: Text(term, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                        backgroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: Colors.black.withValues(alpha: 0.03),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100),
                          side: const BorderSide(color: Color(0xFFF1F5F9)),
                        ),
                        onPressed: () {
                          _ctrl.text = term;
                          _search(term);
                        },
                      )).toList(),
                    ),
                    const SizedBox(height: 32),

                    // Quick Categories
                    const Text(
                      'Jelajahi Kategori',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                    ),
                    const SizedBox(height: 12),
                    prov.categories.isEmpty
                        ? const Text('Memuat kategori...', style: TextStyle(color: AppTheme.textLight, fontSize: 12, fontWeight: FontWeight.w600))
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: prov.categories.take(6).map((cat) {
                              final catColor = parseHexColor(cat.color, AppTheme.primary);
                              final icon = getCategoryIcon(cat.icon);
                              return ActionChip(
                                avatar: Icon(icon, size: 13, color: catColor),
                                label: Text(cat.name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textDark)),
                                backgroundColor: catColor.withValues(alpha: 0.05),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(100),
                                  side: BorderSide(color: catColor.withValues(alpha: 0.1)),
                                ),
                                onPressed: () {
                                  _ctrl.text = cat.name;
                                  _search(cat.name);
                                },
                              );
                            }).toList(),
                          ),
                  ],
                ),
              )
            : prov.loading
                ? ListView.builder(
                    itemCount: 5,
                    itemBuilder: (context, index) => const PlaceCardShimmer(),
                  )
                : prov.places.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.error.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.search_off_rounded, size: 48, color: AppTheme.error),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Tidak ditemukan hasil untuk\n"${_ctrl.text}"',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.w600, fontSize: 13, height: 1.4),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: prov.places.length,
                        itemBuilder: (context, i) {
                          final place = prov.places[i];
                          return PlaceCard(
                            place: place,
                            isFavorite: prov.isFavorite(place.id),
                            onFavoriteTap: () {
                              if (!context.read<AuthProvider>().isLoggedIn) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Silakan login terlebih dahulu untuk menyimpan favorit.')),
                                );
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const AuthScreen()),
                                );
                              } else {
                                prov.toggleFavorite(place.id);
                              }
                            },
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => DetailScreen(
                                      placeId: place.id)),
                            ),
                          );
                        },
                      ),
      );
    });
  }
}

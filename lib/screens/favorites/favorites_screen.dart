import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/places_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/widgets.dart';
import '../../theme/app_theme.dart';
import '../detail/detail_screen.dart';
import '../auth/auth_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.read<AuthProvider>().isLoggedIn) {
        context.read<PlacesProvider>().fetchFavorites();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Favorit Saya')),
      body: !auth.isLoggedIn
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lock_outline,
                    size: 72, color: AppTheme.textLight),
                const SizedBox(height: 16),
                const Text('Login untuk melihat dan menyimpan favorit',
                    style: TextStyle(color: AppTheme.textLight),
                    textAlign: TextAlign.center),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  ),
                  icon: const Icon(Icons.login),
                  label: const Text('Login / Daftar'),
                ),
              ]),
            )
          : Consumer<PlacesProvider>(builder: (context, prov, _) {
              if (prov.loading) {
                return ListView.builder(
                  itemCount: 4,
                  itemBuilder: (context, index) => const PlaceCardShimmer(),
                );
              }
              if (prov.favorites.isEmpty) {
                return const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.favorite_border,
                        size: 72, color: AppTheme.textLight),
                    SizedBox(height: 12),
                    Text('Belum ada tempat favorit.',
                        style: TextStyle(color: AppTheme.textLight)),
                    SizedBox(height: 4),
                    Text('Tap ❤ di kartu tempat untuk menyimpan.',
                        style: TextStyle(
                            fontSize: 12, color: AppTheme.textLight)),
                  ]),
                );
              }
              return RefreshIndicator(
                onRefresh: prov.fetchFavorites,
                child: ListView.builder(
                  itemCount: prov.favorites.length,
                  itemBuilder: (context, i) {
                    final place = prov.favorites[i];
                    return PlaceCard(
                      place: place,
                      isFavorite: true,
                      onFavoriteTap: () => prov.toggleFavorite(place.id),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                DetailScreen(placeId: place.id)),
                      ),
                    );
                  },
                ),
              );
            }),
    );
  }
}

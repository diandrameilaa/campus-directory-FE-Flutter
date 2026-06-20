import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/models.dart';
import '../../providers/places_provider.dart';
import '../../providers/route_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../detail/detail_screen.dart';

/// Layar peta utama menggunakan flutter_map (OpenStreetMap)
/// dengan integrasi LocationIQ Directions API untuk polyline rute
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  Place? _selectedPlace;
  int? _mapCategoryId;

  static const _defaultCenter =
      LatLng(AppConfig.defaultLat, AppConfig.defaultLng);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<PlacesProvider>();
      if (prov.places.isEmpty) prov.fetchPlaces();
    });
  }

  // ── Go to user location ────────────────────────────────────
  Future<void> _goToUserLocation() async {
    final prov = context.read<PlacesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    await prov.fetchUserLocation();

    if (prov.userPos == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('GPS tidak tersedia')),
      );
      return;
    }
    _mapController.move(
      LatLng(prov.userPos!.latitude, prov.userPos!.longitude),
      16.0,
    );
  }

  // ── Request route via LocationIQ ───────────────────────────
  Future<void> _requestRoute(Place place) async {
    final prov = context.read<PlacesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (prov.userPos == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Aktifkan GPS terlebih dahulu untuk melihat rute.'),
        ),
      );
      return;
    }

    final routeProv = context.read<RouteProvider>();
    // Minta rute dari RouteProvider (memanggil LocationIQ Directions API)
    await routeProv.fetchRoute(
          originLat: prov.userPos!.latitude,
          originLng: prov.userPos!.longitude,
          destination: place,
        );

    if (routeProv.error != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(routeProv.error!),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  // ── Fit map to show full route ─────────────────────────────
  void _fitRouteOnMap(RouteResult route, PlacesProvider prov) {
    if (route.polylineCoords.isEmpty) return;

    final points = route.polylineCoords
        .map((c) => LatLng(c[0], c[1]))
        .toList();

    // Tambahkan posisi user juga
    if (prov.userPos != null) {
      points.add(LatLng(prov.userPos!.latitude, prov.userPos!.longitude));
    }

    // Hitung bounds
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(
          LatLng(minLat, minLng),
          LatLng(maxLat, maxLng),
        ),
        padding: const EdgeInsets.all(60),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<PlacesProvider, RouteProvider>(
      builder: (context, prov, routeProv, _) {
        final filteredPlaces = _mapCategoryId == null
            ? prov.places
            : prov.places.where((p) => p.categoryId == _mapCategoryId).toList();

        // Center peta di posisi user jika tersedia
        final center = prov.userPos != null
            ? LatLng(prov.userPos!.latitude, prov.userPos!.longitude)
            : _defaultCenter;

        // Build polyline dari route result
        final List<LatLng> routePoints = routeProv.currentRoute != null
            ? routeProv.currentRoute!.polylineCoords
                .map((c) => LatLng(c[0], c[1]))
                .toList()
            : [];

        // Fit ke rute setelah render jika baru dapat rute
        if (routeProv.hasRoute && routePoints.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _fitRouteOnMap(routeProv.currentRoute!, prov);
          });
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Peta Kampus'),
            actions: [
              // Filter radius
              PopupMenuButton<double>(
                icon: const Icon(Icons.tune_rounded),
                tooltip: 'Filter radius nearby',
                onSelected: (r) => prov.setNearbyRadius(r),
                itemBuilder: (_) => [0.5, 1.0, 2.0, 5.0]
                    .map((r) => PopupMenuItem(
                        value: r, child: Text('Radius $r km', style: const TextStyle(fontWeight: FontWeight.w600))))
                    .toList(),
              ),
              // Hapus rute aktif
              if (routeProv.hasRoute)
                IconButton(
                  icon: const Icon(Icons.clear_rounded),
                  tooltip: 'Hapus rute',
                  onPressed: () {
                    routeProv.clearRoute();
                    setState(() => _selectedPlace = null);
                  },
                ),
            ],
          ),

          body: Stack(
            children: [
              // ── Flutter Map (OpenStreetMap) ──────────────
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: AppConfig.defaultZoom,
                  onTap: (tapPosition, point) => setState(() => _selectedPlace = null),
                ),
                children: [
                  // OSM Tile layer
                  TileLayer(
                    urlTemplate: AppConfig.mapTileUrl,
                    userAgentPackageName: 'com.campus.directory',
                    maxZoom: 19,
                  ),

                  // ── Polyline rute dari LocationIQ ─────────
                  if (routePoints.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: routePoints,
                          strokeWidth: 5.0,
                          color: AppTheme.routeColor,
                          borderStrokeWidth: 2.0,
                          borderColor: AppTheme.routeColor.withValues(alpha: 0.35),
                        ),
                      ],
                    ),

                  // ── Marker tempat ─────────────────────────
                  MarkerLayer(
                    markers: [
                      // Marker lokasi user
                      if (prov.userPos != null)
                        Marker(
                          point: LatLng(prov.userPos!.latitude,
                              prov.userPos!.longitude),
                          width: 44,
                          height: 44,
                          child: const _UserMarker(),
                        ),

                      // Marker destinasi rute
                      if (routeProv.destination != null)
                        Marker(
                          point: LatLng(routeProv.destination!.lat,
                              routeProv.destination!.lng),
                          width: 48,
                          height: 48,
                          child: const _DestinationMarker(),
                        ),

                      // Marker semua tempat
                      ...filteredPlaces.map((place) => Marker(
                            point: LatLng(place.lat, place.lng),
                            width: 42,
                            height: 42,
                            child: GestureDetector(
                              onTap: () {
                                setState(() => _selectedPlace = place);
                                _mapController.move(
                                    LatLng(place.lat, place.lng), 16);
                              },
                              child: _PlaceMarker(
                                categoryName: place.categoryName,
                                categoryColor: place.categoryColor,
                                categoryIcon: place.categoryIcon,
                                isSelected:
                                    _selectedPlace?.id == place.id,
                              ),
                            ),
                          )),
                    ],
                  ),
                ],
              ),

              // ── Floating Category Chips ──────────────────
              Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      // "Semua" chip
                      GestureDetector(
                        onTap: () => setState(() => _mapCategoryId = null),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: _mapCategoryId == null
                                ? AppTheme.primary
                                : Colors.white,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: _mapCategoryId == null
                                  ? AppTheme.primary
                                  : Colors.grey.shade200,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.all_inclusive_rounded,
                                size: 16,
                                color: _mapCategoryId == null
                                    ? Colors.white
                                    : AppTheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text('Semua',
                                  style: TextStyle(
                                    color: _mapCategoryId == null
                                        ? Colors.white
                                        : AppTheme.textDark,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  )),
                            ],
                          ),
                        ),
                      ),
                      // Other category chips
                      ...prov.categories.map((cat) {
                        final isSel = _mapCategoryId == cat.id;
                        final catColor = parseHexColor(cat.color, AppTheme.primary);
                        final icon = getCategoryIcon(cat.icon);
                        return GestureDetector(
                          onTap: () => setState(() => _mapCategoryId = cat.id),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSel ? catColor : Colors.white,
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                color: isSel ? catColor : Colors.grey.shade200,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  icon,
                                  size: 16,
                                  color: isSel ? Colors.white : catColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  cat.name,
                                  style: TextStyle(
                                    color: isSel ? Colors.white : AppTheme.textDark,
                                    fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),

              // ── Loading overlay routing ──────────────────
              if (routeProv.loading)
                Positioned(
                  top: 16,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Card(
                      elevation: 8,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2)),
                          const SizedBox(width: 12),
                          const Text('Mengambil rute...', style: TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
                  ),
                ),

              // ── Loading places overlay ───────────────────
              if (prov.loading && !routeProv.loading)
                Positioned(
                  top: 16,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Card(
                      elevation: 8,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2)),
                          const SizedBox(width: 10),
                          const Text('Memuat data...', style: TextStyle(fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                ),

              // ── GPS Button ───────────────────────────────
              Positioned(
                right: 16,
                bottom: _selectedPlace != null
                    ? 260
                    : (routeProv.hasRoute ? 210 : 80),
                child: FloatingActionButton.small(
                  heroTag: 'gps',
                  backgroundColor: Colors.white,
                  elevation: 6,
                  onPressed: _goToUserLocation,
                  child: prov.gpsLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child:
                              CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location_rounded,
                          color: AppTheme.primary),
                ),
              ),

              // ── Refresh Places Button ────────────────────
              Positioned(
                right: 16,
                bottom: _selectedPlace != null
                    ? 310
                    : (routeProv.hasRoute ? 260 : 130),
                child: FloatingActionButton.small(
                  heroTag: 'refresh',
                  backgroundColor: Colors.white,
                  elevation: 6,
                  onPressed: () async {
                    await prov.fetchPlaces();
                  },
                  child: const Icon(Icons.refresh_rounded,
                      color: AppTheme.primary),
                ),
              ),

              // ── Route Info Panel (bawah) ─────────────────
              if (routeProv.hasRoute && _selectedPlace == null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: RouteInfoCard(
                    route: routeProv.currentRoute!,
                    placeName: routeProv.destination?.name ?? '',
                    onClose: () {
                      routeProv.clearRoute();
                    },
                  ),
                ),

              // ── Selected Place Bottom Card ───────────────
              if (_selectedPlace != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _PlaceBottomCard(
                    place: _selectedPlace!,
                    isLoadingRoute: routeProv.loading,
                    onClose: () =>
                        setState(() => _selectedPlace = null),
                    onDetail: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              DetailScreen(placeId: _selectedPlace!.id)),
                    ),
                    onRoute: () => _requestRoute(_selectedPlace!),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─── User Location Marker ─────────────────────────────────────
class _UserMarker extends StatelessWidget {
  const _UserMarker();

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.accent, width: 3),
          boxShadow: [
            BoxShadow(
                color: AppTheme.accent.withValues(alpha: 0.4),
                blurRadius: 10)
          ],
        ),
        child: const Center(
          child:
              Icon(Icons.person_pin_circle_rounded, color: AppTheme.accent, size: 22),
        ),
      );
}

// ─── Destination Marker ───────────────────────────────────────
class _DestinationMarker extends StatelessWidget {
  const _DestinationMarker();

  @override
  Widget build(BuildContext context) => const Icon(
        Icons.location_pin,
        color: AppTheme.secondary,
        size: 48,
        shadows: [
          Shadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 3))
        ],
      );
}

// ─── Place Marker ─────────────────────────────────────────────
class _PlaceMarker extends StatelessWidget {
  final String categoryName;
  final String? categoryColor;
  final String? categoryIcon;
  final bool isSelected;

  const _PlaceMarker({
    required this.categoryName,
    this.categoryColor,
    this.categoryIcon,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final color = parseHexColor(categoryColor, AppTheme.primary);
    final icon = getCategoryIcon(categoryIcon);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
            color: Colors.white, width: isSelected ? 3 : 2),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: isSelected ? 0.6 : 0.35),
              blurRadius: isSelected ? 12 : 6)
        ],
      ),
      width: isSelected ? 42 : 34,
      height: isSelected ? 42 : 34,
      child: Center(
        child: Icon(icon, color: Colors.white, size: isSelected ? 20 : 16),
      ),
    );
  }
}

// ─── Place Bottom Card ────────────────────────────────────────
class _PlaceBottomCard extends StatelessWidget {
  final Place place;
  final bool isLoadingRoute;
  final VoidCallback onClose;
  final VoidCallback onDetail;
  final VoidCallback onRoute;

  const _PlaceBottomCard({
    required this.place,
    required this.isLoadingRoute,
    required this.onClose,
    required this.onDetail,
    required this.onRoute,
  });

  @override
  Widget build(BuildContext context) {
    final catColor = parseHexColor(place.categoryColor, AppTheme.primary);

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.1), blurRadius: 24, offset: const Offset(0, 4))
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(place.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16, color: AppTheme.textDark, letterSpacing: 0.2),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  place.categoryName,
                  style: TextStyle(
                    color: catColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ]),
          ),
          IconButton(onPressed: onClose, icon: const Icon(Icons.close_rounded)),
        ]),

        if (place.address != null) ...[
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.location_on_rounded,
                size: 15, color: AppTheme.textLight),
            const SizedBox(width: 6),
            Expanded(
              child: Text(place.address!,
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textLight, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
          ]),
        ],

        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.star_rounded, size: 16, color: Colors.amber),
          const SizedBox(width: 4),
          Text(place.ratingText,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.textDark)),
          const SizedBox(width: 4),
          Text('(${place.reviewCount})',
              style: const TextStyle(fontSize: 11, color: AppTheme.textLight, fontWeight: FontWeight.w500)),
          if (place.distanceKm != null) ...[
            const SizedBox(width: 14),
            const Icon(Icons.near_me_rounded, size: 14, color: AppTheme.primary),
            const SizedBox(width: 4),
            Text(place.distanceText,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w700)),
          ],
          if (place.priceRange != null) ...[
            const SizedBox(width: 14),
            Text(place.priceRange!,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.success, fontWeight: FontWeight.w700)),
          ],
        ]),

        const SizedBox(height: 18),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onDetail,
              icon: const Icon(Icons.info_outline_rounded, size: 16),
              label: const Text('Detail'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: isLoadingRoute ? null : onRoute,
              icon: isLoadingRoute
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.directions_rounded, size: 16),
              label: Text(isLoadingRoute ? 'Memuat...' : 'Rute'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                  foregroundColor: Colors.white,
                  shadowColor: AppTheme.success.withValues(alpha: 0.2),
                  elevation: 2),
            ),
          ),
        ]),
      ]),
    );
  }
}

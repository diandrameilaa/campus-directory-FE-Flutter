import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../providers/places_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/route_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../auth/auth_screen.dart';

class DetailScreen extends StatefulWidget {
  final int placeId;
  const DetailScreen({super.key, required this.placeId});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final _api = ApiService();
  Place?         _place;
  List<Review>   _reviews = [];
  ReviewSummary? _summary;
  bool           _loading = true;
  String?        _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final prov = context.read<PlacesProvider>();
      final pos  = prov.userPos;

      final results = await Future.wait([
        _api.getPlaceById(widget.placeId,
            lat: pos?.latitude, lng: pos?.longitude),
        _api.getReviews(widget.placeId),
        _api.getReviewSummary(widget.placeId),
      ]);

      if (!mounted) return;
      setState(() {
        _place   = results[0] as Place;
        _reviews = results[1] as List<Review>;
        _summary = results[2] as ReviewSummary;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error   = 'Gagal memuat detail. Periksa koneksi kamu.';
        _loading = false;
      });
    }
  }

  // ── Route via LocationIQ (in-map polyline) ─────────────────
  Future<void> _showRouteOnMap(Place place) async {
    final prov = context.read<PlacesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    
    if (prov.userPos == null) {
      messenger.showSnackBar(
        const SnackBar(
            content: Text('Aktifkan GPS untuk melihat rute.')),
      );
      return;
    }

    final routeProv = context.read<RouteProvider>();
    // Fetch rute via LocationIQ
    await routeProv.fetchRoute(
          originLat:   prov.userPos!.latitude,
          originLng:   prov.userPos!.longitude,
          destination: place,
        );

    if (routeProv.error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(routeProv.error!),
            backgroundColor: AppTheme.error),
      );
      return;
    }

    // Kembali ke HomeScreen dan switch ke tab Peta
    navigator.pop();
  }

  // ── Buka di Google Maps (fallback) ─────────────────────────
  Future<void> _openExternalMap(Place place,
      {String mode = 'driving'}) async {
    final prov = context.read<PlacesProvider>();
    final String url;

    if (prov.userPos != null) {
      url = 'https://www.google.com/maps/dir/?api=1'
          '&origin=${prov.userPos!.latitude},${prov.userPos!.longitude}'
          '&destination=${place.lat},${place.lng}'
          '&travelmode=$mode';
    } else {
      url = 'https://www.google.com/maps/dir/?api=1'
          '&destination=${place.lat},${place.lng}'
          '&travelmode=$mode';
    }

    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ── Call phone ─────────────────────────────────────────────
  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null || _place == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded,
                size: 64, color: AppTheme.textLight),
            const SizedBox(height: 12),
            Text(_error ?? 'Data tidak ditemukan'),
            const SizedBox(height: 12),
            ElevatedButton(
                onPressed: _load, child: const Text('Coba Lagi')),
          ]),
        ),
      );
    }

    final place    = _place!;
    final routeProv = context.watch<RouteProvider>();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Hero image ──────────────────────────────────
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Builder(
                builder: (context) {
                  final allPhotos = <String>{
                    if (place.photoUrl != null) place.photoUrl!,
                    ...place.photos,
                  }.toList();

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      if (allPhotos.isEmpty)
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppTheme.primary, AppTheme.secondary],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: const Center(
                              child: Icon(Icons.place_rounded,
                                  size: 64, color: Colors.white)),
                        )
                      else if (allPhotos.length == 1)
                        CachedNetworkImage(
                          imageUrl: allPhotos.first,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) => Container(
                            color: AppTheme.primary.withValues(alpha: 0.3),
                            child: const Center(
                                child: Icon(Icons.place_rounded,
                                    size: 64, color: Colors.white)),
                          ),
                        )
                      else
                        StatefulBuilder(
                          builder: (ctx, setStatePhoto) {
                            int currentIdx = 0;
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                PageView.builder(
                                  itemCount: allPhotos.length,
                                  onPageChanged: (idx) => setStatePhoto(() => currentIdx = idx),
                                  itemBuilder: (ctx, idx) => CachedNetworkImage(
                                    imageUrl: allPhotos[idx],
                                    fit: BoxFit.cover,
                                    errorWidget: (context, url, error) => Container(
                                      color: AppTheme.primary.withValues(alpha: 0.3),
                                      child: const Center(
                                          child: Icon(Icons.place_rounded,
                                              size: 64, color: Colors.white)),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 16,
                                  bottom: 16,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.6),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${currentIdx + 1}/${allPhotos.length}',
                                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                        ),
                      // Dark gradient overlay for readability
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.black.withValues(alpha: 0.35), Colors.transparent],
                            begin: Alignment.topCenter,
                            end: Alignment.center,
                          ),
                        ),
                      ),
                    ],
                  );
                }
              ),
            ),
            actions: [
              // Favorite button in circular card
              Consumer<PlacesProvider>(builder: (ctx, p, _) => Container(
                margin: const EdgeInsets.only(right: 8),
                decoration: const BoxDecoration(
                  color: Colors.black26,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(
                    p.isFavorite(place.id)
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: p.isFavorite(place.id)
                        ? AppTheme.secondary
                        : Colors.white,
                  ),
                  onPressed: () {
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
                      p.toggleFavorite(place.id);
                    }
                  },
                ),
              )),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                // ── Name + Category + Verified ────────────
                Row(children: [
                  Expanded(
                    child: Text(place.name,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.textDark, letterSpacing: 0.2)),
                  ),
                  if (place.isVerified)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Tooltip(
                        message: 'Tempat Terverifikasi',
                        child: Icon(Icons.verified_rounded,
                            color: AppTheme.accent, size: 22),
                      ),
                    ),
                ]),
                const SizedBox(height: 6),
                
                // Dynamic color badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: parseHexColor(place.categoryColor, AppTheme.primary).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(place.categoryName,
                      style: TextStyle(
                          color: parseHexColor(place.categoryColor, AppTheme.primary), 
                          fontWeight: FontWeight.w800, 
                          fontSize: 11)),
                ),

                // ── Action Buttons Row ────────────────────
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ActionButton(
                      icon: Icons.directions_rounded,
                      label: 'Rute',
                      color: AppTheme.primary,
                      onTap: routeProv.loading ? null : () => _showRouteOnMap(place),
                    ),
                    if (place.phone != null)
                      _ActionButton(
                        icon: Icons.phone_rounded,
                        label: 'Telepon',
                        color: AppTheme.accent,
                        onTap: () => _callPhone(place.phone!),
                      ),
                    if (place.website != null && place.website!.isNotEmpty)
                      _ActionButton(
                        icon: Icons.language_rounded,
                        label: 'Website',
                        color: AppTheme.secondary,
                        onTap: () async {
                          final uri = Uri.parse(place.website!);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                      ),
                    _ActionButton(
                      icon: Icons.share_rounded,
                      label: 'Bagikan',
                      color: AppTheme.textLight,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Tautan untuk ${place.name} disalin ke papan klip!')),
                        );
                      },
                    ),
                  ],
                ),

                // ── Rating Dashboard ──────────────────────
                if (_summary != null) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left block: Big average rating
                        Expanded(
                          flex: 2,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                place.ratingText,
                                style: const TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.textDark,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              RatingBarIndicator(
                                rating: place.rating,
                                itemSize: 13,
                                itemBuilder: (context, index) =>
                                    const Icon(Icons.star_rounded, color: Colors.amber),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${place.reviewCount} ulasan',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textLight,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Divider
                        Container(
                          width: 1.5,
                          height: 70,
                          color: const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(width: 16),
                        // Right block: Rating distribution bars
                        Expanded(
                          flex: 3,
                          child: _RatingDistribution(summary: _summary!),
                        ),
                      ],
                    ),
                  ),
                ],

                const Divider(height: 32, color: Color(0xFFF1F5F9)),

                // ── Info rows ─────────────────────────────
                _InfoRow(Icons.location_on_rounded, place.address ?? 'Alamat tidak tersedia'),
                if (place.phone != null)
                  InkWell(
                    onTap: () => _callPhone(place.phone!),
                    child: _InfoRow(Icons.phone_rounded, place.phone!,
                        color: AppTheme.accent),
                  ),
                if (place.website != null && place.website!.isNotEmpty)
                  InkWell(
                    onTap: () async {
                      final uri = Uri.parse(place.website!);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    child: _InfoRow(Icons.language_rounded, place.website!,
                        color: AppTheme.primary),
                  ),
                if (place.openHours != null)
                  _InfoRow(Icons.access_time_filled_rounded, place.openHours!),
                if (place.priceRange != null)
                  _InfoRow(Icons.monetization_on_rounded, place.priceRange!,
                      color: AppTheme.success),
                if (place.tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: place.tags
                        .map((tag) => Chip(
                              label: Text('#$tag',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                              backgroundColor: AppTheme.primary.withValues(alpha: 0.05),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide.none),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              visualDensity: VisualDensity.compact,
                            ))
                        .toList(),
                  ),
                ],

                const Divider(height: 32, color: Color(0xFFF1F5F9)),

                // ── Description ───────────────────────────
                if (place.description != null) ...[
                  const Text('Deskripsi',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16, color: AppTheme.textDark)),
                  const SizedBox(height: 8),
                  Text(place.description!,
                      style: const TextStyle(
                          color: AppTheme.textLight, height: 1.6, fontWeight: FontWeight.w500, fontSize: 13)),
                  const Divider(height: 32, color: Color(0xFFF1F5F9)),
                ],

                // ── Route buttons ─────────────────────────
                const Text('Navigasi & Peta',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16, color: AppTheme.textDark)),
                const SizedBox(height: 12),

                // Tombol utama: Lihat Rute di Peta (LocationIQ)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: routeProv.loading
                        ? null
                        : () => _showRouteOnMap(place),
                    icon: routeProv.loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.map_rounded),
                    label: Text(routeProv.loading
                        ? 'Mengambil rute...'
                        : 'Lihat Rute di Peta'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        shadowColor: AppTheme.primary.withValues(alpha: 0.25),
                        elevation: 4,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
                const SizedBox(height: 10),

                // Info rute jika sudah ada
                if (routeProv.hasRoute &&
                    routeProv.destination?.id == place.id) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceAround,
                        children: [
                      Column(children: [
                        const Icon(Icons.straighten_rounded,
                            color: AppTheme.primary, size: 18),
                        const SizedBox(height: 4),
                        Text(routeProv.currentRoute!.distanceText,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppTheme.textDark)),
                        const Text('Jarak',
                            style: TextStyle(
                                fontSize: 11, color: AppTheme.textLight, fontWeight: FontWeight.w600)),
                      ]),
                      Column(children: [
                        const Icon(Icons.access_time_rounded,
                            color: AppTheme.primary, size: 18),
                        const SizedBox(height: 4),
                        Text(routeProv.currentRoute!.durationText,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppTheme.textDark)),
                        const Text('Estimasi',
                            style: TextStyle(
                                fontSize: 11, color: AppTheme.textLight, fontWeight: FontWeight.w600)),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 10),
                ],

                // Tombol alternatif: buka Google Maps
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _openExternalMap(place, mode: 'driving'),
                      icon: const Icon(Icons.directions_car_rounded, size: 16),
                      label: const Text('Google Maps'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _openExternalMap(place, mode: 'walking'),
                      icon: const Icon(Icons.directions_walk_rounded, size: 16),
                      label: const Text('Jalan Kaki'),
                    ),
                  ),
                ]),

                // Attribution LocationIQ
                const SizedBox(height: 12),
                Center(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.route_rounded,
                        size: 11, color: AppTheme.textLight),
                    const SizedBox(width: 4),
                    const Text('Routing by LocationIQ Directions API',
                        style: TextStyle(
                            fontSize: 10, color: AppTheme.textLight, fontWeight: FontWeight.w600)),
                  ]),
                ),

                const Divider(height: 32, color: Color(0xFFF1F5F9)),

                // ── Reviews ───────────────────────────────
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                  const Text('Ulasan & Pengalaman',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16, color: AppTheme.textDark)),
                  TextButton.icon(
                    onPressed: () {
                      if (!context.read<AuthProvider>().isLoggedIn) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Silakan login terlebih dahulu untuk menulis ulasan.')),
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AuthScreen()),
                        );
                      } else {
                        _showAddReviewDialog(context);
                      }
                    },
                    icon: const Icon(Icons.rate_review_rounded, size: 16),
                    label: const Text('Tulis Ulasan'),
                  ),
                ]),
                const SizedBox(height: 10),

                if (_reviews.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('Belum ada ulasan. Jadilah yang pertama!',
                          style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.w600, fontSize: 12),
                          textAlign: TextAlign.center),
                    ),
                  )
                else
                  ..._reviews.map((r) => ReviewCard(review: r)),

                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddReviewDialog(BuildContext context) async {
    double rating = 5;
    final ctrl    = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(builder: (ctx, setS) {
        return Padding(
          padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(100)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Tulis Ulasan Kamu',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textDark)),
            const SizedBox(height: 14),
            Center(
              child: RatingBar.builder(
                initialRating: rating,
                minRating: 1,
                itemCount: 5,
                itemSize: 38,
                itemBuilder: (context, index) =>
                    const Icon(Icons.star_rounded, color: Colors.amber),
                onRatingUpdate: (r) => setS(() => rating = r),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(
                  hintText: 'Bagikan pengalaman kamu di sini...'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await _api.addReview(
                        widget.placeId, rating.toInt(), ctrl.text.trim());
                    navigator.pop();
                    _load();
                    messenger.showSnackBar(
                      const SnackBar(
                          content: Text('Ulasan berhasil ditambahkan!')),
                    );
                  } catch (_) {
                    navigator.pop();
                    messenger.showSnackBar(
                      const SnackBar(
                          content: Text('Gagal menambahkan ulasan.'),
                          backgroundColor: AppTheme.error),
                    );
                  }
                },
                child: const Text('Kirim Ulasan'),
              ),
            ),
          ]),
        );
      }),
    );
  }
}

// ─── Helpers ─────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  const _InfoRow(this.icon, this.text, {this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18,
              color: color ?? AppTheme.primary),
          const SizedBox(width: 10),
          Expanded(
              child: Text(text,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: color ?? AppTheme.textDark,
                      height: 1.4))),
        ]),
      );
}

class _RatingDistribution extends StatelessWidget {
  final ReviewSummary summary;
  const _RatingDistribution({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [5, 4, 3, 2, 1].map((star) {
        final count = summary.distribution[star] ?? 0;
        final pct = summary.total > 0 ? count / summary.total : 0.0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.5),
          child: Row(children: [
            Text('$star', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textDark)),
            const SizedBox(width: 4),
            const Icon(Icons.star_rounded, size: 13, color: Colors.amber),
            const SizedBox(width: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: LinearProgressIndicator(
                  value: pct.toDouble(),
                  minHeight: 6,
                  backgroundColor: Colors.grey.shade100,
                  color: AppTheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 20,
              child: Text('$count',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textLight, fontWeight: FontWeight.bold)),
            ),
          ]),
        );
      }).toList(),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: color),
          style: IconButton.styleFrom(
            backgroundColor: color.withValues(alpha: 0.08),
            padding: const EdgeInsets.all(14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.textDark.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}

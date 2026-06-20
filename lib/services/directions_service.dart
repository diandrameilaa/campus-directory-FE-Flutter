import 'package:dio/dio.dart';
import 'package:google_polyline_algorithm/google_polyline_algorithm.dart';
import '../config/app_config.dart';
import '../models/models.dart';

/// ─────────────────────────────────────────────────────────────
/// DirectionsService
///
/// Integrasi dengan LocationIQ Directions API untuk mencari rute
/// tercepat antara dua atau lebih koordinat.
///
/// Dokumentasi API:
/// https://locationiq.com/docs-html/index.html#directions
///
/// Request Format:
/// GET https://us1.locationiq.com/v1/directions/driving/{coordinates}
///   ?key=TOKEN
///   &geometries=polyline    (format geometri — kita pakai polyline)
///   &overview=full          (polyline penuh, bukan disederhanakan)
///   &steps=false            (tidak perlu step-by-step)
///   &alternatives=false     (ambil satu rute terbaik)
///
/// Coordinate Order: LONGITUDE,LATITUDE (bukan lat,lng!)
///    Format: lng1,lat1;lng2,lat2;...
///
/// Response Fields yang kita gunakan:
/// - routes[0].geometry     → encoded polyline string
/// - routes[0].distance     → total jarak dalam meter
/// - routes[0].duration     → estimasi waktu dalam detik
/// - routes[0].legs[0].summary → nama jalan utama (opsional)
/// ─────────────────────────────────────────────────────────────
class DirectionsService {
  static final DirectionsService _instance = DirectionsService._internal();
  factory DirectionsService() => _instance;

  late final Dio _dio;

  DirectionsService._internal() {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ));
  }

  /// Dapatkan rute dari [originLat],[originLng] ke [destLat],[destLng]
  ///
  /// Menggunakan LocationIQ Directions (Driving) API.
  ///
  /// Returns [RouteResult] berisi:
  ///   - polylineCoords: List of `[lat, lng]` untuk digambar di peta
  ///   - distanceMeters: total jarak
  ///   - durationSeconds: estimasi waktu
  ///
  /// Throws [Exception] jika:
  ///   - API key tidak valid (401)
  ///   - Tidak ada rute (NoRoute)
  ///   - Koneksi gagal
  Future<RouteResult> getRoute({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) async {
    // ── Build coordinate string ─────────────────────────────
    // LocationIQ order: LONGITUDE,LATITUDE (dibalik dari biasa!)
    final coordinates =
        '${originLng.toStringAsFixed(6)},${originLat.toStringAsFixed(6)}'
        ';'
        '${destLng.toStringAsFixed(6)},${destLat.toStringAsFixed(6)}';

    // ── Build URL ───────────────────────────────────────────
    final url =
        '${AppConfig.locationIqDirectionsBase}/$coordinates';

    // ── Query parameters ────────────────────────────────────
    final params = {
      'key': AppConfig.locationIqKey,
      'geometries': 'polyline',   // encoded polyline format (default Google)
      'overview': 'full',          // full polyline (tidak disederhanakan)
      'steps': 'false',            // tidak butuh turn-by-turn
      'alternatives': 'false',     // hanya rute terbaik
    };

    try {
      final response = await _dio.get(url, queryParameters: params);
      final data = response.data;

      // ── Cek status dari LocationIQ ──────────────────────
      // Response sukses: { "code": "Ok", "routes": [...], "waypoints": [...] }
      final code = data['code']?.toString().toLowerCase();
      if (code != 'ok') {
        // Kode error dari LocationIQ: NoRoute, InvalidInput, dll
        throw Exception('LocationIQ: ${data['code']} - ${data['message'] ?? 'No route found'}');
      }

      // ── Parse routes ────────────────────────────────────
      // routes adalah array, ambil elemen pertama (rute terbaik)
      final routes = data['routes'];
      if (routes == null || (routes is List && routes.isEmpty)) {
        throw Exception('Tidak ada rute yang ditemukan.');
      }

      // routes bisa berupa Map (objek tunggal) atau List
      final route = routes is List ? routes[0] : routes;

      final double distanceMeters =
          (route['distance'] as num?)?.toDouble() ?? 0;
      final double durationSeconds =
          (route['duration'] as num?)?.toDouble() ?? 0;

      // ── Parse summary dari legs ─────────────────────────
      String? summary;
      final legs = route['legs'];
      if (legs != null) {
        final leg = legs is List ? legs[0] : legs;
        summary = leg['summary']?.toString();
      }

      // ── Decode polyline ─────────────────────────────────
      // LocationIQ mengembalikan Google-encoded polyline string
      // Contoh: "k~myHtp^KeA_@aEACCW"
      // google_polyline_algorithm menghasilkan List of `List of num` [[lat, lng], ...]
      final encodedPolyline = route['geometry']?.toString() ?? '';
      final List<List<double>> coords = _decodePolyline(encodedPolyline);

      return RouteResult(
        polylineCoords:  coords,
        distanceMeters:  distanceMeters,
        durationSeconds: durationSeconds,
        summary:         summary?.isNotEmpty == true ? summary : null,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('LocationIQ API key tidak valid. Periksa AppConfig.locationIqKey.');
      }
      if (e.response?.statusCode == 429) {
        throw Exception('Batas request LocationIQ tercapai. Coba lagi nanti.');
      }
      throw Exception('Gagal menghubungi LocationIQ: ${e.message}');
    }
  }

  /// Decode encoded polyline string → List of `[lat, lng]`
  ///
  /// Package google_polyline_algorithm menghasilkan ``List<List<num>>``
  /// di mana setiap elemen adalah `[lat * 1e5, lng * 1e5]` jika raw,
  /// atau `[lat, lng]` jika sudah didecode.
  List<List<double>> _decodePolyline(String encoded) {
    if (encoded.isEmpty) return [];
    try {
      // decodePolyline mengembalikan List<List<num>> [[lat, lng], ...]
      final decoded = decodePolyline(encoded);
      return decoded
          .map((point) => [
                point[0].toDouble(),
                point[1].toDouble(),
              ])
          .toList();
    } catch (e) {
      // Jika decode gagal, kembalikan list kosong
      return [];
    }
  }

  /// Hitung rute dengan waypoints tengah (max 25 koordinat per request)
  ///
  /// Berguna untuk rute dengan banyak titik singgah
  Future<RouteResult> getRouteWithWaypoints({
    required List<Map<String, double>> points, // [{lat, lng}, ...]
  }) async {
    if (points.length < 2) {
      throw Exception('Minimal 2 titik diperlukan untuk routing.');
    }
    if (points.length > 25) {
      throw Exception('Maksimal 25 titik per request (batasan LocationIQ).');
    }

    // Order: LONGITUDE,LATITUDE
    final coordinates = points
        .map((p) =>
            '${p['lng']!.toStringAsFixed(6)},${p['lat']!.toStringAsFixed(6)}')
        .join(';');

    final url = '${AppConfig.locationIqDirectionsBase}/$coordinates';
    final params = {
      'key': AppConfig.locationIqKey,
      'geometries': 'polyline',
      'overview': 'full',
      'steps': 'false',
      'alternatives': 'false',
    };

    try {
      final response = await _dio.get(url, queryParameters: params);
      final data = response.data;
      final code = data['code']?.toString().toLowerCase();
      if (code != 'ok') {
        throw Exception('LocationIQ: ${data['code']}');
      }

      final routes = data['routes'];
      final route = routes is List ? routes[0] : routes;
      final encodedPolyline = route['geometry']?.toString() ?? '';

      // Hitung total jarak & durasi dari semua legs
      double totalDistance = 0;
      double totalDuration = 0;
      final legs = route['legs'];
      if (legs is List) {
        for (final leg in legs) {
          totalDistance += (leg['distance'] as num?)?.toDouble() ?? 0;
          totalDuration += (leg['duration'] as num?)?.toDouble() ?? 0;
        }
      } else {
        totalDistance = (route['distance'] as num?)?.toDouble() ?? 0;
        totalDuration = (route['duration'] as num?)?.toDouble() ?? 0;
      }

      return RouteResult(
        polylineCoords:  _decodePolyline(encodedPolyline),
        distanceMeters:  totalDistance,
        durationSeconds: totalDuration,
      );
    } on DioException catch (e) {
      throw Exception('Gagal mendapatkan rute: ${e.message}');
    }
  }
}

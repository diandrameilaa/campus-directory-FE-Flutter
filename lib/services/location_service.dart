import 'package:geolocator/geolocator.dart';

/// Service untuk mengambil lokasi GPS pengguna
class LocationService {
  LocationService._();

  /// Minta izin dan ambil posisi saat ini
  /// Returns null jika GPS tidak tersedia atau izin ditolak
  static Future<Position?> getCurrentPosition() async {
    // 1. Cek apakah location service aktif
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    // 2. Cek dan minta permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    // 3. Ambil posisi dengan timeout 10 detik
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (_) {
      // Fallback ke posisi terakhir yang diketahui
      return await Geolocator.getLastKnownPosition();
    }
  }

  /// Stream posisi user untuk update real-time
  static Stream<Position> positionStream() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 15, // update setiap 15 meter
        ),
      );

  /// Hitung jarak lurus antara dua titik (meter)
  static double distanceBetween(
          double lat1, double lng1, double lat2, double lng2) =>
      Geolocator.distanceBetween(lat1, lng1, lat2, lng2);

  /// Cek apakah GPS permission sudah diberikan
  static Future<bool> hasPermission() async {
    final perm = await Geolocator.checkPermission();
    return perm == LocationPermission.always ||
        perm == LocationPermission.whileInUse;
  }
}

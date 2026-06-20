/// ─── App Configuration ────────────────────────────────────────
/// Ganti nilai-nilai di bawah ini sesuai setup kamu
class AppConfig {
  AppConfig._();

  // ── Backend API ────────────────────────────────────────────
  /// URL backend setelah deploy ke Railway / Render / VPS
  static const String apiBase = 'https://web-production-9293a.up.railway.app/api';

  // ── LocationIQ ─────────────────────────────────────────────
  /// Daftar gratis di https://locationiq.com → dapat 5000 req/hari
  static const String locationIqKey = 'pk.e7b59109660518dd1d61c8e28835804a';

  /// Base URL untuk Directions API
  static const String locationIqDirectionsBase =
      'https://us1.locationiq.com/v1/directions/driving';

  /// Tile URL untuk peta OpenStreetMap via LocationIQ
  /// Alternatif gratis tanpa API key: https://tile.openstreetmap.org/{z}/{x}/{y}.png
  static const String mapTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  // ── Map defaults ───────────────────────────────────────────
  /// Koordinat default kampus (ubah sesuai kampus kamu)
  static const double defaultLat = -7.5560;
  static const double defaultLng = 112.2280;
  static const double defaultZoom = 15.0;

  // ── Nearby default ─────────────────────────────────────────
  static const double defaultNearbyRadius = 1.0; // km

  // ── Timeouts ───────────────────────────────────────────────
  static const int connectTimeoutSec = 10;
  static const int receiveTimeoutSec = 15;
}

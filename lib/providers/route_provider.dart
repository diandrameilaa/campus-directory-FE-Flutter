import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/directions_service.dart';

/// State management untuk fitur rute (LocationIQ Directions API)
class RouteProvider extends ChangeNotifier {
  final DirectionsService _directionsService = DirectionsService();

  RouteResult? _currentRoute;
  bool         _loading  = false;
  String?      _error;
  Place?       _destination;

  RouteResult? get currentRoute  => _currentRoute;
  bool         get loading       => _loading;
  String?      get error         => _error;
  Place?       get destination   => _destination;
  bool         get hasRoute      => _currentRoute != null;

  /// Minta rute dari lokasi user ke tempat tujuan
  /// Menggunakan LocationIQ Directions (Driving) API
  Future<void> fetchRoute({
    required double originLat,
    required double originLng,
    required Place destination,
  }) async {
    _loading     = true;
    _error       = null;
    _destination = destination;
    notifyListeners();

    try {
      _currentRoute = await _directionsService.getRoute(
        originLat: originLat,
        originLng: originLng,
        destLat:   destination.lat,
        destLng:   destination.lng,
      );
      _error = null;
    } catch (e) {
      _error = _parseError(e.toString());
      _currentRoute = null;
    }

    _loading = false;
    notifyListeners();
  }

  /// Hapus rute yang sedang aktif
  void clearRoute() {
    _currentRoute = null;
    _destination  = null;
    _error        = null;
    notifyListeners();
  }

  String _parseError(String raw) {
    if (raw.contains('API key')) {
      return 'LocationIQ API key tidak valid. Periksa konfigurasi.';
    }
    if (raw.contains('NoRoute') || raw.contains('No route')) {
      return 'Tidak ada rute yang ditemukan ke lokasi ini.';
    }
    if (raw.contains('429') || raw.contains('batas request')) {
      return 'Batas request LocationIQ tercapai. Coba lagi nanti.';
    }
    if (raw.contains('SocketException') || raw.contains('DioException')) {
      return 'Tidak dapat terhubung ke server routing.';
    }
    return 'Gagal mengambil rute. Coba lagi.';
  }
}

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';

class PlacesProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  // ─── State ──────────────────────────────────────────────────
  List<Place>    _places      = [];
  List<Place>    _nearby      = [];
  List<Place>    _favorites   = [];
  List<Category> _categories  = [];
  Position?      _userPos;
  bool           _loading     = false;
  bool           _gpsLoading  = false;
  String?        _error;
  int?           _selectedCategoryId;
  String         _searchQuery  = '';
  double         _nearbyRadius = AppConfig.defaultNearbyRadius;

  // ─── Getters ────────────────────────────────────────────────
  List<Place>    get places      => _places;
  List<Place>    get nearby      => _nearby;
  List<Place>    get favorites   => _favorites;
  List<Category> get categories  => _categories;
  Position?      get userPos     => _userPos;
  bool           get loading     => _loading;
  bool           get gpsLoading  => _gpsLoading;
  String?        get error       => _error;
  int?           get selectedCategoryId => _selectedCategoryId;
  double         get nearbyRadius => _nearbyRadius;
  bool           get hasLocation => _userPos != null;

  // ─── Init ────────────────────────────────────────────────────
  Future<void> init() async {
    await Future.wait([
      fetchCategories(),
      fetchUserLocation(),
    ]);
    await fetchPlaces();
  }

  // ─── Location ────────────────────────────────────────────────
  Future<void> fetchUserLocation() async {
    _gpsLoading = true;
    notifyListeners();

    final pos = await LocationService.getCurrentPosition();
    _userPos    = pos;
    _gpsLoading = false;
    notifyListeners();
  }

  // ─── Categories ──────────────────────────────────────────────
  Future<void> fetchCategories() async {
    try {
      _categories = await _api.getCategories();
      notifyListeners();
    } catch (_) {}
  }

  // ─── Places ──────────────────────────────────────────────────
  Future<void> fetchPlaces({String? sort}) async {
    _setLoading(true);
    try {
      final autoSort = _userPos != null ? 'distance' : 'name';
      _places = await _api.getPlaces(
        categoryId: _selectedCategoryId,
        search:     _searchQuery.isEmpty ? null : _searchQuery,
        lat:        _userPos?.latitude,
        lng:        _userPos?.longitude,
        sort:       sort ?? autoSort,
      );
      _error = null;
    } catch (e) {
      _error = _friendlyError(e);
    }
    _setLoading(false);
  }

  Future<void> fetchNearby() async {
    if (_userPos == null) {
      _error = 'GPS tidak tersedia. Aktifkan lokasi terlebih dahulu.';
      notifyListeners();
      return;
    }
    _setLoading(true);
    try {
      _nearby = await _api.getNearby(
        lat:        _userPos!.latitude,
        lng:        _userPos!.longitude,
        radius:     _nearbyRadius,
        categoryId: _selectedCategoryId,
      );
      _error = null;
    } catch (e) {
      _error = _friendlyError(e);
    }
    _setLoading(false);
  }

  // ─── Favorites ───────────────────────────────────────────────
  Future<void> fetchFavorites() async {
    try {
      _favorites = await _api.getFavorites();
      notifyListeners();
    } catch (e) {
      _error = _friendlyError(e);
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(int placeId) async {
    final isFav = _favorites.any((p) => p.id == placeId);
    try {
      if (isFav) {
        await _api.removeFavorite(placeId);
        _favorites.removeWhere((p) => p.id == placeId);
      } else {
        await _api.addFavorite(placeId);
        await fetchFavorites();
        return;
      }
      notifyListeners();
    } catch (_) {}
  }

  bool isFavorite(int placeId) => _favorites.any((p) => p.id == placeId);

  void clearFavorites() {
    _favorites = [];
    notifyListeners();
  }

  // ─── Filters ─────────────────────────────────────────────────
  void selectCategory(int? id) {
    _selectedCategoryId = id;
    notifyListeners();
    fetchPlaces();
  }

  void setSearch(String query) {
    _searchQuery = query;
    if (query.isEmpty) {
      fetchPlaces();
    } else {
      fetchPlaces();
    }
  }

  void clearSearch() {
    _searchQuery = '';
    fetchPlaces();
  }

  void setNearbyRadius(double km) {
    _nearbyRadius = km;
    fetchNearby();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ─── Helpers ─────────────────────────────────────────────────
  void _setLoading(bool val) {
    _loading = val;
    notifyListeners();
  }

  String _friendlyError(dynamic e) {
    final msg = e.toString();
    if (msg.contains('SocketException') ||
        msg.contains('NetworkException') ||
        msg.contains('DioException')) {
      return 'Tidak dapat terhubung ke server.\nPeriksa koneksi internet kamu.';
    }
    if (msg.contains('401') || msg.contains('Unauthorized')) {
      return 'Sesi kamu sudah berakhir. Silakan login ulang.';
    }
    return 'Terjadi kesalahan. Coba lagi.';
  }
}

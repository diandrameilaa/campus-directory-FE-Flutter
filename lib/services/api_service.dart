import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/models.dart';

/// Service untuk komunikasi dengan Backend REST API
/// Base URL: AppConfig.apiBase
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late final Dio _dio;

  ApiService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBase,
      connectTimeout: Duration(seconds: AppConfig.connectTimeoutSec),
      receiveTimeout: Duration(seconds: AppConfig.receiveTimeoutSec),
      headers: {'Content-Type': 'application/json'},
    ));

    // Attach JWT token on every request
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (err, handler) {
        // Teruskan error ke caller untuk ditangani di layer UI
        handler.next(err);
      },
    ));

    // HTTP logger (hanya di debug mode)
    _dio.interceptors.add(PrettyDioLogger(
      requestHeader: false,
      requestBody: true,
      responseBody: true,
      compact: true,
    ));
  }

  // ─── Auth ──────────────────────────────────────────────────
  /// POST /api/auth/login
  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _dio.post('/auth/login',
        data: {'email': email, 'password': password});
    return Map<String, dynamic>.from(res.data['data']);
  }

  /// POST /api/auth/register
  Future<Map<String, dynamic>> register(
      String name, String email, String password) async {
    final res = await _dio.post('/auth/register',
        data: {'name': name, 'email': email, 'password': password});
    return Map<String, dynamic>.from(res.data['data']);
  }

  /// GET /api/auth/me
  Future<User> getMe() async {
    final res = await _dio.get('/auth/me');
    return User.fromJson(res.data['data']);
  }

  /// PUT /api/auth/change-password
  Future<void> changePassword(String oldPass, String newPass) async {
    await _dio.put('/auth/change-password',
        data: {'old_password': oldPass, 'new_password': newPass});
  }

  // ─── Categories ────────────────────────────────────────────
  /// GET /api/categories
  Future<List<Category>> getCategories() async {
    final res = await _dio.get('/categories');
    return (res.data['data'] as List)
        .map((e) => Category.fromJson(e))
        .toList();
  }

  // ─── Places ────────────────────────────────────────────────
  /// GET /api/places
  /// Mendukung: ?category, search, lat, lng, radius, tags, sort, page, limit
  Future<List<Place>> getPlaces({
    int? categoryId,
    String? search,
    double? lat,
    double? lng,
    double? radius,
    String sort = 'name',
    int page = 1,
    int limit = 30,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'limit': limit,
      'sort': sort,
    };
    if (categoryId != null) params['category'] = categoryId;
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (lat != null) params['lat'] = lat;
    if (lng != null) params['lng'] = lng;
    if (radius != null) params['radius'] = radius;

    final res = await _dio.get('/places', queryParameters: params);
    return (res.data['data'] as List).map((e) => Place.fromJson(e)).toList();
  }

  /// GET /api/places/:id?lat=&lng=
  Future<Place> getPlaceById(int id, {double? lat, double? lng}) async {
    final params = <String, dynamic>{};
    if (lat != null) params['lat'] = lat;
    if (lng != null) params['lng'] = lng;
    final res = await _dio.get('/places/$id', queryParameters: params);
    return Place.fromJson(res.data['data']);
  }

  /// GET /api/places/nearby?lat=&lng=&radius=&limit=
  Future<List<Place>> getNearby({
    required double lat,
    required double lng,
    double radius = 1.0,
    int? categoryId,
    int limit = 20,
  }) async {
    final params = <String, dynamic>{
      'lat': lat,
      'lng': lng,
      'radius': radius,
      'limit': limit,
    };
    if (categoryId != null) params['category'] = categoryId;
    final res = await _dio.get('/places/nearby', queryParameters: params);
    return (res.data['data'] as List).map((e) => Place.fromJson(e)).toList();
  }

  // ─── Reviews ───────────────────────────────────────────────
  /// GET /api/places/:id/reviews
  Future<List<Review>> getReviews(int placeId,
      {int page = 1, int limit = 20}) async {
    final res = await _dio.get('/places/$placeId/reviews',
        queryParameters: {'page': page, 'limit': limit});
    return (res.data['data'] as List).map((e) => Review.fromJson(e)).toList();
  }

  /// GET /api/places/:id/reviews/summary
  Future<ReviewSummary> getReviewSummary(int placeId) async {
    final res = await _dio.get('/places/$placeId/reviews/summary');
    return ReviewSummary.fromJson(res.data['data']);
  }

  /// POST /api/places/:id/reviews — [auth required]
  Future<void> addReview(int placeId, int rating, String? comment) async {
    await _dio.post('/places/$placeId/reviews',
        data: {'rating': rating, 'comment': comment});
  }

  // ─── Favorites ─────────────────────────────────────────────
  /// GET /api/favorites — [auth required]
  Future<List<Place>> getFavorites() async {
    final res = await _dio.get('/favorites');
    return (res.data['data'] as List).map((e) => Place.fromJson(e)).toList();
  }

  /// POST /api/favorites/:placeId — [auth required]
  Future<void> addFavorite(int placeId) async {
    await _dio.post('/favorites/$placeId');
  }

  /// DELETE /api/favorites/:placeId — [auth required]
  Future<void> removeFavorite(int placeId) async {
    await _dio.delete('/favorites/$placeId');
  }

  /// GET /api/favorites/check/:placeId — [auth required]
  Future<bool> checkFavorite(int placeId) async {
    final res = await _dio.get('/favorites/check/$placeId');
    return res.data['data']['is_favorite'] == true;
  }
}

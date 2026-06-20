// ─────────────────────────────────────────────────────────────
// models/models.dart
// Semua model data untuk Campus Directory
// ─────────────────────────────────────────────────────────────

// ── Place ────────────────────────────────────────────────────
class Place {
  final int id;
  final String name;
  final String? address;
  final double lat;
  final double lng;
  final String? description;
  final String? phone;
  final String? openHours;
  final String? website;
  final String? photoUrl;
  final List<String> photos;
  final List<String> tags;
  final String? priceRange;
  final double rating;
  final int reviewCount;
  final bool isVerified;
  final int categoryId;
  final String categoryName;
  final String? categoryIcon;
  final String? categoryColor;
  final double? distanceKm;

  const Place({
    required this.id,
    required this.name,
    this.address,
    required this.lat,
    required this.lng,
    this.description,
    this.phone,
    this.openHours,
    this.website,
    this.photoUrl,
    this.photos = const [],
    this.tags = const [],
    this.priceRange,
    required this.rating,
    required this.reviewCount,
    this.isVerified = false,
    required this.categoryId,
    required this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    this.distanceKm,
  });

  factory Place.fromJson(Map<String, dynamic> j) => Place(
        id:            j['id'],
        name:          j['name'] ?? '',
        address:       j['address'],
        lat:           _toDouble(j['lat']),
        lng:           _toDouble(j['lng']),
        description:   j['description'],
        phone:         j['phone'],
        openHours:     j['open_hours'],
        website:       j['website'],
        photoUrl:      j['photo_url'],
        photos:        (j['photos'] as List?)?.map((e) => e.toString()).toList() ?? [],
        tags:          (j['tags'] as List?)?.map((e) => e.toString()).toList() ?? [],
        priceRange:    j['price_range'],
        rating:        _toDouble(j['rating']),
        reviewCount:   j['review_count'] ?? 0,
        isVerified:    j['is_verified'] ?? false,
        categoryId:    j['category_id'] ?? 0,
        categoryName:  j['category_name'] ?? '',
        categoryIcon:  j['category_icon'],
        categoryColor: j['category_color'],
        distanceKm:    j['distance_km'] != null ? _toDouble(j['distance_km']) : null,
      );

  String get distanceText {
    if (distanceKm == null) return '';
    if (distanceKm! < 1) return '${(distanceKm! * 1000).toInt()} m';
    return '${distanceKm!.toStringAsFixed(1)} km';
  }

  String get ratingText => rating.toStringAsFixed(1);
}

// ── Category ─────────────────────────────────────────────────
class Category {
  final int id;
  final String name;
  final String? icon;
  final String? color;
  final int placeCount;

  const Category({
    required this.id,
    required this.name,
    this.icon,
    this.color,
    this.placeCount = 0,
  });

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id:         j['id'],
        name:       j['name'] ?? '',
        icon:       j['icon'],
        color:      j['color'],
        placeCount: j['place_count'] ?? 0,
      );
}

// ── Review ───────────────────────────────────────────────────
class Review {
  final int id;
  final int rating;
  final String? comment;
  final int userId;
  final String userName;
  final String? userAvatar;
  final String createdAt;

  const Review({
    required this.id,
    required this.rating,
    this.comment,
    required this.userId,
    required this.userName,
    this.userAvatar,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> j) => Review(
        id:         j['id'],
        rating:     j['rating'],
        comment:    j['comment'],
        userId:     j['user_id'] ?? 0,
        userName:   j['user_name'] ?? 'Anonim',
        userAvatar: j['avatar_url'],
        createdAt:  j['created_at'] ?? '',
      );
}

// ── ReviewSummary ────────────────────────────────────────────
class ReviewSummary {
  final double avgRating;
  final int total;
  final Map<int, int> distribution; // star -> count

  const ReviewSummary({
    required this.avgRating,
    required this.total,
    required this.distribution,
  });

  factory ReviewSummary.fromJson(Map<String, dynamic> j) => ReviewSummary(
        avgRating: _toDouble(j['avg_rating']),
        total:     j['total'] ?? 0,
        distribution: {
          5: j['five'] ?? 0,
          4: j['four'] ?? 0,
          3: j['three'] ?? 0,
          2: j['two'] ?? 0,
          1: j['one'] ?? 0,
        },
      );
}

// ── User ─────────────────────────────────────────────────────
class User {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? avatarUrl;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.avatarUrl,
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
        id:        j['id'],
        name:      j['name'] ?? '',
        email:     j['email'] ?? '',
        role:      j['role'] ?? 'user',
        avatarUrl: j['avatar_url'],
      );

  bool get isAdmin => role == 'admin';
  String get initials => name.isNotEmpty ? name[0].toUpperCase() : '?';
}

// ── RouteResult (LocationIQ Directions API) ───────────────────
class RouteResult {
  /// Daftar koordinat polyline yang sudah didecode
  final List<List<double>> polylineCoords; // [[lat, lng], ...]
  final double distanceMeters;
  final double durationSeconds;
  final String? summary;

  const RouteResult({
    required this.polylineCoords,
    required this.distanceMeters,
    required this.durationSeconds,
    this.summary,
  });

  String get distanceText {
    if (distanceMeters < 1000) return '${distanceMeters.toInt()} m';
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  String get durationText {
    final minutes = (durationSeconds / 60).ceil();
    if (minutes < 60) return '$minutes menit';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return '$h jam ${m > 0 ? '$m menit' : ''}';
  }
}

double _toDouble(dynamic value, [double defaultValue = 0.0]) {
  if (value == null) return defaultValue;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

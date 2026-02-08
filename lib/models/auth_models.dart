import '../core/utils/helpers.dart';

enum DevicePlatform {
  ios,
  android,
  web;

  String get value {
    switch (this) {
      case DevicePlatform.ios:
        return 'IOS';
      case DevicePlatform.android:
        return 'ANDROID';
      case DevicePlatform.web:
        return 'WEB';
    }
  }

  static DevicePlatform fromString(String value) {
    switch (value.toUpperCase()) {
      case 'IOS':
        return DevicePlatform.ios;
      case 'ANDROID':
        return DevicePlatform.android;
      case 'WEB':
        return DevicePlatform.web;
      default:
        return DevicePlatform.android;
    }
  }
}

enum UserTier {
  free,
  premium;

  String get value {
    switch (this) {
      case UserTier.free:
        return 'FREE';
      case UserTier.premium:
        return 'PREMIUM';
    }
  }

  static UserTier fromString(String value) {
    switch (value.toUpperCase()) {
      case 'FREE':
        return UserTier.free;
      case 'PREMIUM':
        return UserTier.premium;
      default:
        return UserTier.free;
    }
  }
}

enum AccountStatus {
  active,
  suspended,
  deleted;

  String get value {
    switch (this) {
      case AccountStatus.active:
        return 'ACTIVE';
      case AccountStatus.suspended:
        return 'SUSPENDED';
      case AccountStatus.deleted:
        return 'DELETED';
    }
  }

  static AccountStatus fromString(String value) {
    switch (value.toUpperCase()) {
      case 'ACTIVE':
        return AccountStatus.active;
      case 'SUSPENDED':
        return AccountStatus.suspended;
      case 'DELETED':
        return AccountStatus.deleted;
      default:
        return AccountStatus.active;
    }
  }
}

class AppUserLocation {
  final int? id;
  final String city;
  final String country;
  final String countryCode;
  final double? lat;
  final double? lng;
  final int? countryId;

  AppUserLocation({
    this.id,
    required this.city,
    required this.country,
    required this.countryCode,
    this.lat,
    this.lng,
    this.countryId,
  });

  factory AppUserLocation.fromJson(Map<String, dynamic> json) {
    return AppUserLocation(
      id: json['id'] as int?,
      city: json['city'] as String,
      country: json['countries']['country'] as String,
      countryCode: json['countries']['iso2'] as String,
      lat: jsonToDouble(json['lat']),
      lng: jsonToDouble(json['lng']),
      countryId: json['country_id'] as int?,
    );
  }

  factory AppUserLocation.fromStorageJson(Map<String, dynamic> json) {
    return AppUserLocation(
      id: json['id'] as int?,
      city: json['city'] as String,
      country: json['country'] as String,
      countryCode: json['countryCode'] as String,
      lat: jsonToDouble(json['lat']),
      lng: jsonToDouble(json['lng']),
      countryId: json['country_id'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'city': city,
      'country': country,
      'countryCode': countryCode,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (countryId != null) 'country_id': countryId,
    };
  }

  AppUserLocation copyWith({
    int? id,
    String? city,
    String? country,
    String? countryCode,
    double? lat,
    double? lng,
    int? countryId,
  }) {
    return AppUserLocation(
      id: id ?? this.id,
      city: city ?? this.city,
      country: country ?? this.country,
      countryCode: countryCode ?? this.countryCode,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      countryId: countryId ?? this.countryId,
    );
  }
}

class AppUserDevice {
  final int? id;
  final DateTime createdAt;
  final int userId;
  final String token;
  final DevicePlatform platform;
  final DateTime? lastActiveAt;

  AppUserDevice({
    this.id,
    required this.createdAt,
    required this.userId,
    required this.token,
    required this.platform,
    this.lastActiveAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'token': token,
      'platform': platform.value,
      if (lastActiveAt != null)
        'last_active_at': lastActiveAt!.toUtc().toIso8601String(),
    };
  }

  factory AppUserDevice.fromJson(Map<String, dynamic> json) {
    return AppUserDevice(
      id: json['id'] as int?,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      userId: json['user_id'] as int,
      token: json['token'] as String,
      platform: DevicePlatform.fromString(json['platform'] as String),
      lastActiveAt: json['last_active_at'] != null
          ? DateTime.parse(json['last_active_at'] as String).toLocal()
          : null,
    );
  }

  AppUserDevice copyWith({
    int? id,
    DateTime? createdAt,
    int? userId,
    String? token,
    DevicePlatform? platform,
    DateTime? lastActiveAt,
  }) {
    return AppUserDevice(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
      token: token ?? this.token,
      platform: platform ?? this.platform,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
    );
  }
}

class AppUser {
  final int? id;
  final String authId;
  final String name;
  final String email;
  final String? photoUrl;
  final UserTier tier;
  final AccountStatus accountStatus;
  final DateTime createdAt;
  final DateTime? lastActiveAt;
  final AppUserLocation? location;
  final List<AppUserDevice>? devices;

  AppUser({
    this.id,
    required this.authId,
    required this.name,
    required this.email,
    this.photoUrl,
    this.tier = UserTier.free,
    this.accountStatus = AccountStatus.active,
    required this.createdAt,
    this.lastActiveAt,
    this.location,
    this.devices,
  });

  Map<String, dynamic> toJson() {
    return {
      'auth_id': authId,
      'name': name,
      'email': email,
      if (photoUrl != null) 'photo_url': photoUrl,
      'tier': tier.value,
      'account_status': accountStatus.value,
      if (lastActiveAt != null)
        'last_active_at': lastActiveAt!.toUtc().toIso8601String(),
      if (location?.id != null) 'location_id': location!.id,
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int?,
      authId: json['auth_id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      photoUrl: json['photo_url'] as String?,
      tier: UserTier.fromString(json['tier'] as String? ?? 'FREE'),
      accountStatus: AccountStatus.fromString(
          json['account_status'] as String? ?? 'ACTIVE'),
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      lastActiveAt: json['last_active_at'] != null
          ? DateTime.parse(json['last_active_at'] as String).toLocal()
          : null,
      location: json['locations'] != null
          ? AppUserLocation.fromJson(json['locations'])
          : null,
      devices: json['devices'] != null
          ? (json['devices'] as List<dynamic>)
              .map((e) => AppUserDevice.fromJson(e))
              .toList()
          : null,
    );
  }

  AppUser copyWith({
    int? id,
    String? authId,
    String? name,
    String? email,
    String? photoUrl,
    UserTier? tier,
    AccountStatus? accountStatus,
    DateTime? createdAt,
    DateTime? lastActiveAt,
    AppUserLocation? location,
    List<AppUserDevice>? devices,
  }) {
    return AppUser(
      id: id ?? this.id,
      authId: authId ?? this.authId,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      tier: tier ?? this.tier,
      accountStatus: accountStatus ?? this.accountStatus,
      createdAt: createdAt ?? this.createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      location: location ?? this.location,
      devices: devices ?? this.devices,
    );
  }
}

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
  });

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'auth_id': authId,
      'name': name,
      'email': email,
      if (photoUrl != null) 'photo_url': photoUrl,
      'tier': tier.value,
      'account_status': accountStatus.value,
      'created_at': createdAt.toUtc().toIso8601String(),
      if (lastActiveAt != null)
        'last_active_at': lastActiveAt!.toUtc().toIso8601String(),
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
    );
  }
}

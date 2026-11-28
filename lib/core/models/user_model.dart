class UserModel {
  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final String role;
  final String? avatarUrl;
  final List<OrganizationMembership> organizations;
  final List<OrganizationMembership> memberships;
  final bool isApproved;

  const UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
    this.role = 'customer',
    this.avatarUrl,
    this.organizations = const [],
    this.memberships = const [],
    this.isApproved = true,
  });

  String get firstName {
    final parts = fullName.trim().split(' ');
    return parts.isNotEmpty ? parts.first : email.split('@').first;
  }

  bool get hasOrganizations =>
      organizations.isNotEmpty || memberships.isNotEmpty;

  bool get isWorker =>
      role == 'worker' || memberships.any((m) => m.role == 'worker');

  bool get isAdmin => role == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    List<OrganizationMembership> parseOrgs(dynamic raw) {
      if (raw is! List) return [];
      return raw
          .map(
            (e) => OrganizationMembership.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    }

    return UserModel(
      id: '${json['id'] ?? ''}',
      email: json['email']?.toString() ?? '',
      fullName:
          json['full_name']?.toString() ??
          json['name']?.toString() ??
          '${json['first_name'] ?? ''} ${json['last_name'] ?? ''}'.trim(),
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? 'customer',
      avatarUrl: json['avatar_url']?.toString(),
      organizations: parseOrgs(json['organizations']),
      memberships: parseOrgs(json['memberships']),
      isApproved: json['is_approved'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'full_name': fullName,
    'phone': phone,
    'role': role,
    'avatar_url': avatarUrl,
    'organizations': organizations.map((e) => e.toJson()).toList(),
    'memberships': memberships.map((e) => e.toJson()).toList(),
    'is_approved': isApproved,
  };

  UserModel copyWith({
    String? fullName,
    String? phone,
    String? avatarUrl,
    String? role,
    List<OrganizationMembership>? organizations,
    List<OrganizationMembership>? memberships,
  }) {
    return UserModel(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      organizations: organizations ?? this.organizations,
      memberships: memberships ?? this.memberships,
      isApproved: isApproved,
    );
  }
}

class OrganizationMembership {
  final String id;
  final String name;
  final String? logoUrl;
  final String role; // owner | manager | worker

  const OrganizationMembership({
    required this.id,
    required this.name,
    this.logoUrl,
    this.role = 'owner',
  });

  factory OrganizationMembership.fromJson(Map<String, dynamic> json) {
    return OrganizationMembership(
      id: '${json['id'] ?? json['organization_id'] ?? ''}',
      name:
          json['name']?.toString() ??
          json['organization_name']?.toString() ??
          '',
      logoUrl: json['logo_url']?.toString() ?? json['logo']?.toString(),
      role: json['role']?.toString() ?? 'owner',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'logo_url': logoUrl,
    'role': role,
  };
}

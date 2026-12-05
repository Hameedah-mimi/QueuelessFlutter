class OrganizationModel {
  final String id;
  final String name;
  final String? description;
  final String? address;
  final String? city;
  final String? state;
  final String? phone;
  final String? email;
  final String? image;
  final String? coverUrl;
  final String? logoUrl;
  final double rating;
  final int reviewsCount;
  final double? distanceKm;
  final bool isOpen;
  final String? closesAt;
  final String? category;
  final bool isFavourite;
  final int workerSelectionFee;
  final List<String> gallery;
  final List<ServiceModel> services;
  final List<WorkerModel> workers;

  const OrganizationModel({
    required this.id,
    required this.name,
    this.description,
    this.address,
    this.city,
    this.state,
    this.phone,
    this.email,
    this.image,
    this.coverUrl,
    this.logoUrl,
    this.rating = 0,
    this.reviewsCount = 0,
    this.distanceKm,
    this.isOpen = true,
    this.closesAt,
    this.category,
    this.isFavourite = false,
    this.workerSelectionFee = 0,
    this.gallery = const [],
    this.services = const [],
    this.workers = const [],
  });

  String get locationLabel {
    final parts = [
      city,
      state,
    ].where((e) => e != null && e.isNotEmpty).toList();
    if (parts.isNotEmpty) return parts.join(', ');
    return address ?? '';
  }

  factory OrganizationModel.fromJson(Map<String, dynamic> json) {
    List<String> gallery = [];
    if (json['gallery'] is List) {
      gallery = (json['gallery'] as List).map((e) => e.toString()).toList();
    }

    return OrganizationModel(
      id: '${json['id']}',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      image: json['image']?.toString() ?? json['cover_url']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      logoUrl: json['logo_url']?.toString(),
      rating: _toDouble(json['rating_avg'] ?? json['rating']) ?? 5.0,
      reviewsCount:
          _toInt(json['rating_count'] ?? json['reviews_count']) ??
          (json['reviews'] is int ? json['reviews'] as int : 0),
      distanceKm: _toDouble(json['distance_km']),
      isOpen: json['is_open'] != false && json['open'] != false,
      closesAt: json['closes_at']?.toString(),
      category:
          json['category']?.toString() ?? json['category_name']?.toString(),
      isFavourite: json['is_favourite'] == true,
      workerSelectionFee: _toInt(json['worker_selection_fee']) ?? 0,
      gallery: gallery,
      services: (json['services'] is List)
          ? (json['services'] as List)
                .map(
                  (e) => ServiceModel.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : const [],
      workers: (json['workers'] is List)
          ? (json['workers'] as List)
                .map(
                  (e) =>
                      WorkerModel.fromJson(Map<String, dynamic>.from(e as Map)),
                )
                .toList()
          : const [],
    );
  }
}

class ServiceModel {
  final String id;
  final String name;
  final String? description;
  final int price;
  final int durationMinutes;
  final String? category;
  final String? image;
  final String? organizationId;

  const ServiceModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.durationMinutes,
    this.category,
    this.image,
    this.organizationId,
  });

  String get priceLabel =>
      '₦${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: '${json['id']}',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      price: _toInt(json['price']) ?? 0,
      durationMinutes:
          _toInt(json['duration_minutes']) ?? _toInt(json['duration']) ?? 60,
      category: json['category']?.toString(),
      image: json['image']?.toString(),
      organizationId:
          '${json['organization'] ?? json['organization_id'] ?? ''}',
    );
  }
}

class WorkerModel {
  final String id;
  final String name;
  final String? title;
  final String? photoUrl;
  final double rating;
  final int reviewsCount;
  final bool available;
  final String? organizationId;

  const WorkerModel({
    required this.id,
    required this.name,
    this.title,
    this.photoUrl,
    this.rating = 0,
    this.reviewsCount = 0,
    this.available = true,
    this.organizationId,
  });

  factory WorkerModel.fromJson(Map<String, dynamic> json) {
    return WorkerModel(
      id: '${json['id']}',
      name: json['name']?.toString() ?? json['full_name']?.toString() ?? '',
      title: json['role_title']?.toString() ?? json['title']?.toString(),
      photoUrl:
          json['photo']?.toString() ??
          json['photo_url']?.toString() ??
          json['avatar_url']?.toString(),
      rating: _toDouble(json['rating']) ?? 0,
      reviewsCount: _toInt(json['reviews_count']) ?? 0,
      available: json['is_active'] != false && json['available'] != false,
      organizationId:
          '${json['organization'] ?? json['organization_id'] ?? ''}',
    );
  }
}

class AppointmentModel {
  final String id;
  final String serviceName;
  final String organizationName;
  final String? organizationId;
  final String? workerName;
  final String? workerId;
  final DateTime? dateTime;
  final DateTime? endAt;
  final int durationMinutes;
  final int price;
  final int workerSelectionFee;
  final String status;
  final String? queueNumber;
  final int? peopleAhead;
  final int? estimatedWaitMinutes;

  const AppointmentModel({
    required this.id,
    required this.serviceName,
    required this.organizationName,
    this.organizationId,
    this.workerName,
    this.workerId,
    this.dateTime,
    this.endAt,
    this.durationMinutes = 60,
    this.price = 0,
    this.workerSelectionFee = 0,
    this.status = 'confirmed',
    this.queueNumber,
    this.peopleAhead,
    this.estimatedWaitMinutes,
  });

  DateTime? get effectiveEndTime =>
      endAt ?? dateTime?.add(Duration(minutes: durationMinutes));

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    DateTime? dt;
    final raw =
        json['start_at'] ??
        json['scheduled_at'] ??
        json['date_time'] ??
        json['datetime'];
    if (raw != null) {
      dt = DateTime.tryParse(raw.toString());
    }
    DateTime? endDt;
    if (json['end_at'] != null) {
      endDt = DateTime.tryParse(json['end_at'].toString());
    }
    return AppointmentModel(
      id: '${json['id']}',
      serviceName:
          json['service_name']?.toString() ??
          json['service']?['name']?.toString() ??
          '',
      organizationName:
          json['organization_name']?.toString() ??
          json['organization']?['name']?.toString() ??
          '',
      organizationId:
          '${json['organization_id'] ?? json['organization']?['id'] ?? ''}',
      workerName:
          json['worker_name']?.toString() ??
          json['worker']?['name']?.toString(),
      workerId: '${json['worker_id'] ?? json['worker']?['id'] ?? ''}',
      dateTime: dt,
      endAt: endDt,
      durationMinutes:
          _toInt(json['duration_minutes'] ?? json['duration']) ?? 60,
      price: _toInt(json['price'] ?? json['service']?['price']) ?? 0,
      workerSelectionFee: _toInt(json['worker_selection_fee']) ?? 0,
      status: json['status']?.toString() ?? 'confirmed',
      queueNumber: json['queue_number']?.toString(),
      peopleAhead: _toInt(json['people_ahead']),
      estimatedWaitMinutes: _toInt(json['estimated_wait_minutes']),
    );
  }
}

double? _toDouble(dynamic v) => v == null ? null : double.tryParse('$v');
int? _toInt(dynamic v) => v == null ? null : num.tryParse('$v')?.toInt();

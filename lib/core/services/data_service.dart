import 'package:dio/dio.dart';
import '../models/organization_model.dart';
import 'api_client.dart';

class DataService {
  final ApiClient api;
  DataService(this.api);

  Future<List<OrganizationModel>> fetchOrganizations({
    String? search,
    String? category,
    bool? openNow,
    double? lat,
    double? lng,
  }) async {
    final q = <String, dynamic>{};
    if (search != null && search.isNotEmpty) q['search'] = search;
    if (category != null && category.isNotEmpty) q['category'] = category;
    if (openNow == true) q['open_now'] = true;
    if (lat != null) q['lat'] = lat;
    if (lng != null) q['lng'] = lng;

    final res = await api.dio.get('/organizations/', queryParameters: q);
    final data = res.data;
    final list = data is Map && data['results'] is List
        ? data['results'] as List
        : data is List
        ? data
        : <dynamic>[];
    return list
        .map(
          (e) =>
              OrganizationModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<OrganizationModel> fetchOrganization(String id) async {
    final res = await api.dio.get('/organizations/$id/');
    return OrganizationModel.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }

  Future<List<Map<String, dynamic>>> fetchCategories() async {
    final res = await api.dio.get('/categories/');
    final data = res.data;
    final list = data is Map && data['results'] is List
        ? data['results'] as List
        : data is List
        ? data
        : <dynamic>[];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> createOrganization(
    Map<String, dynamic> body,
  ) async {
    final res = await api.dio.post('/manage/organizations/', data: body);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<List<AppointmentModel>> fetchAppointments({
    String? status,
    String? scope,
    String? organizationId,
  }) async {
    final q = <String, dynamic>{};
    if (status != null) q['status'] = status;
    if (scope != null && scope.isNotEmpty) q['scope'] = scope;
    if (organizationId != null && organizationId.isNotEmpty) {
      q['organization_id'] = organizationId;
    }
    final res = await api.dio.get('/appointments/', queryParameters: q);
    final data = res.data;
    final list = data is Map && data['results'] is List
        ? data['results'] as List
        : data is List
        ? data
        : <dynamic>[];
    return list
        .map(
          (e) => AppointmentModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<AppointmentModel> createAppointment(Map<String, dynamic> body) async {
    final res = await api.dio.post('/appointments/', data: body);
    return AppointmentModel.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }

  Future<void> cancelAppointment(String id, {String reason = ''}) async {
    await api.dio.post(
      '/appointments/$id/cancel/',
      data: {if (reason.isNotEmpty) 'reason': reason},
    );
  }

  Future<List<Map<String, dynamic>>> fetchNotifications() async {
    final res = await api.dio.get('/notifications/');
    final data = res.data;
    final list = data is Map && data['results'] is List
        ? data['results'] as List
        : data is List
        ? data
        : <dynamic>[];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<MultipartFile> fileFromPath(String path, {String? filename}) {
    return MultipartFile.fromFile(path, filename: filename);
  }
}

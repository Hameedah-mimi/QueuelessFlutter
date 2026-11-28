import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../config/api_config.dart';

class ApiClient {
  late final Dio dio;
  FirebaseAuth? _auth;

  ApiClient({FirebaseAuth? auth}) {
    try {
      if (Firebase.apps.isNotEmpty) {
        _auth = auth ?? FirebaseAuth.instance;
      } else {
        _auth = auth;
      }
    } catch (_) {
      _auth = auth;
    }

    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.apiV1,
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final user = _auth?.currentUser;
            if (user != null) {
              final token = await user.getIdToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            }
          } catch (_) {}
          if (options.data is FormData) {
            options.headers.remove('Content-Type');
          }
          handler.next(options);
        },
        onError: (e, handler) => handler.next(e),
      ),
    );
  }

  static String extractError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final err = data['error'];
        if (err is Map && err['message'] != null) return err['message'].toString();
        if (data['detail'] != null) return data['detail'].toString();
        if (data['message'] != null) return data['message'].toString();
        for (final v in data.values) {
          if (v is List && v.isNotEmpty) return v.first.toString();
          if (v is String && v.isNotEmpty) return v;
        }
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'Connection timed out. Check your network and backend.';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'Cannot reach server at ${ApiConfig.baseUrl}. Is Django running?';
      }
      final code = error.response?.statusCode;
      if (code != null) return 'Request failed ($code)';
      return error.message ?? 'Request failed';
    }
    return error.toString();
  }

  bool isNetworkError(Object error) {
    if (error is! DioException) return false;
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.response?.statusCode == 502 ||
        error.response?.statusCode == 503;
  }
}

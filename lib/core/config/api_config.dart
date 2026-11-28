import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  ApiConfig._();

  static const String _defineUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_defineUrl.isNotEmpty) {
      return _defineUrl.replaceAll(RegExp(r'/$'), '');
    }
    if (!kIsWeb) {
      try {
        if (Platform.isAndroid) return 'http://10.0.2.2:4360';
      } catch (_) {}
    }
    return 'http://127.0.0.1:4360';
  }

  static String get apiV1 => '$baseUrl/api/v1';

  static String resolveMediaUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('/')) return '$baseUrl$url';
    const hosts = [
      'http://127.0.0.1:4360',
      'http://localhost:4360',
      'http://10.0.2.2:4360',
      'http://127.0.0.1:8000',
      'http://localhost:8000',
    ];
    for (final host in hosts) {
      if (url.startsWith(host)) return url.replaceFirst(host, baseUrl);
    }
    return url;
  }
}

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  ApiClient()
    : dio = Dio(
        BaseOptions(
          baseUrl: const String.fromEnvironment(
            'API_BASE_URL',
            defaultValue: 'http://localhost:8000',
          ),
          connectTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'Accept': 'application/json'},
        ),
      );

  final Dio dio;

  String resolveImageUrl(String path) {
    final uri = Uri.parse(dio.options.baseUrl).resolve(path);
    debugPrint("The image uri is ${uri.toString()}");
    return uri.toString();
  }
}

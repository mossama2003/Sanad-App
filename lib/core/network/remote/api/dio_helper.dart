import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../../end_points.dart';
import 'dio_interceptors.dart';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

class DioHelper {
  static Dio? dio;

  static late CookieJar cookieJar;

  static Future<void> init() async {
    dio = Dio(
      BaseOptions(
        baseUrl: BASE_URL,
        followRedirects: false,
        receiveDataWhenStatusError: true,
        validateStatus: (status) => status! < 500,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        maxRedirects: 5,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    cookieJar = await _createCookieJar();

    dio!.interceptors.add(CookieManager(cookieJar));

    dio!.interceptors.add(DioInterceptors(dio!));

    if (kDebugMode) {
      dio!.interceptors.add(
        PrettyDioLogger(
          error: true,
          request: true,
          requestBody: true,
          responseBody: true,
          requestHeader: true,
          responseHeader: true,
        ),
      );
    }
  }

  /// Persistent cookie jar (stores the refresh-token cookie on disk).
  ///
  /// It is stored in the application documents directory (NOT the cache
  /// directory) so the session survives app restarts and "clear cache".
  /// Falls back to an in-memory jar if the storage is not available.
  static Future<CookieJar> _createCookieJar() async {
    try {
      final dir = await getApplicationDocumentsDirectory();

      return PersistCookieJar(storage: FileStorage('${dir.path}/.cookies/'));
    } catch (e) {
      debugPrint('COOKIE JAR ERROR => $e');

      return CookieJar();
    }
  }

  static String _buildUrl(String url, {bool useFullUrl = false}) {
    if (useFullUrl) return url;

    return '$BASE_URL$url';
  }

  static Future<Response> get({
    required String url,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
    dynamic data,
    Options? options,
    bool useFullUrl = false,
  }) async {
    return await dio!.get(
      _buildUrl(url, useFullUrl: useFullUrl || url.startsWith('http')),
      queryParameters: query,
      data: data,
      options: options ?? Options(headers: headers),
    );
  }

  static Future<Response> post({
    required String url,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
    dynamic data,
    Options? options,
    bool useFullUrl = false,
  }) async {
    return await dio!.post(
      _buildUrl(url, useFullUrl: useFullUrl),
      data: data,
      queryParameters: query,
      options: options ?? Options(headers: headers),
    );
  }

  static Future<Response> put({
    required String url,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
    dynamic data,
    Options? options,
    bool useFullUrl = false,
  }) async {
    return await dio!.put(
      _buildUrl(url, useFullUrl: useFullUrl),
      data: data,
      queryParameters: query,
      options: options ?? Options(headers: headers),
    );
  }

  static Future<Response> patch({
    required String url,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
    dynamic data,
    Options? options,
    bool useFullUrl = false,
  }) async {
    return await dio!.patch(
      _buildUrl(url, useFullUrl: useFullUrl),
      data: data,
      queryParameters: query,
      options: options ?? Options(headers: headers),
    );
  }

  static Future<Response> delete({
    required String url,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
    dynamic data,
    Options? options,
    bool useFullUrl = false,
  }) async {
    return await dio!.delete(
      _buildUrl(url, useFullUrl: useFullUrl),
      data: data,
      queryParameters: query,
      options: options ?? Options(headers: headers),
    );
  }
}

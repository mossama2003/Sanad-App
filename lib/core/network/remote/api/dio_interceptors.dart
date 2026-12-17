import 'package:dio/dio.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../end_points.dart';
import '../../local/cache/cache_helper.dart';

/// An interceptor that handles the error responses from a [DIO] request.
class DioInterceptors extends Interceptor {
  final Dio dio;

  DioInterceptors(this.dio);

  /// Endpoints that must NEVER receive an `Authorization` header.
  ///
  /// If a stale / expired access token is sent to one of these endpoints,
  /// the server rejects the request with:
  /// "Given token not valid for any token type"
  /// even though the endpoint itself is public.
  static final List<String> _publicEndpoints = [
    SIGN_IN,
    SIGN_UP,
    REFRESH_TOKEN,
    PASSWORD_RESET,
    PASSWORD_RESET_CONFIRM,
  ];

  bool _isPublicEndpoint(RequestOptions options) {
    final path = options.uri.path;

    return _publicEndpoints.any((endpoint) => path.endsWith(endpoint));
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final String? lang = CacheHelper.get(CacheKeys.lang);

    final String? accessToken = CacheHelper.get(CacheKeys.accessToken);

    if (lang != null && lang.isNotEmpty) {
      options.headers['lang'] = lang;
    }

    if (_isPublicEndpoint(options)) {
      // Public endpoint: make sure no token is sent.
      options.headers.remove('Authorization');
    } else if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }

    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    return handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 || err.response?.statusCode == 403) {
      final refreshToken = CacheHelper.get(CacheKeys.refreshToken);

      if (refreshToken != null) {
        try {
          final response = await dio.post(
            REFRESH_TOKEN,
            data: {"refresh": refreshToken},
          );

          if (response.statusCode == 200) {
            final newAccessToken = response.data['access'];

            await CacheHelper.save(CacheKeys.accessToken, newAccessToken);

            final options = err.requestOptions;

            options.headers['Authorization'] = 'Bearer $newAccessToken';

            final retryResponse = await dio.fetch(options);

            return handler.resolve(retryResponse);
          }
        } catch (e) {
          debugPrint("REFRESH TOKEN ERROR => $e");
        }
      }
    }

    return handler.next(err);
  }
}

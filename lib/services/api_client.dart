import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_endpoint.dart';
import 'session_store.dart';

const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: '',
);

class ApiClient {
  ApiClient({String? baseUrl})
      : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ??
                resolveApiEndpoint(
                  configuredUrl: apiBaseUrl,
                  isWeb: kIsWeb,
                  pageUri: Uri.base,
                ),
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
            sendTimeout: const Duration(seconds: 10),
          ),
        );

  final Dio dio;
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final store = ref.read(sessionStoreProvider);
  final client = ApiClient();
  client.dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      final token = store.token;
      if (token != null) {
        options.headers.putIfAbsent('Authorization', () => 'Bearer $token');
      }
      handler.next(options);
    },
    onResponse: (response, handler) {
      final request = response.requestOptions;
      final authorization = request.headers['Authorization'];
      if (authorization != null &&
          authorization != 'Bearer ${store.token}' &&
          !request.path.startsWith('/api/auth/')) {
        handler.reject(DioException(
            requestOptions: request, type: DioExceptionType.cancel));
        return;
      }
      handler.next(response);
    },
    onError: (error, handler) {
      final token = store.token;
      if (error.response?.statusCode == 401 &&
          token != null &&
          error.requestOptions.headers['Authorization'] == 'Bearer $token' &&
          !error.requestOptions.path.startsWith('/api/auth/')) {
        store.clear(expectedToken: token).catchError((Object _) {});
      }
      handler.next(error);
    },
  ));
  ref.onDispose(() => client.dio.close());
  return client;
});

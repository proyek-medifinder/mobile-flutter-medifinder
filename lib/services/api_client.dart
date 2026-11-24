import 'package:dio/dio.dart';
import 'package:medifinder/config/api_config.dart';
import 'package:medifinder/services/auth_session_store.dart';

class ApiClient {
  final Dio dio;

  ApiClient()
    : dio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.apiBase,
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 10),
          headers: {'Accept': 'application/json'},
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await AuthSessionStore.getStoredToken();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
        onError: (DioException error, handler) async {
          // Tangani token kedaluwarsa atau tidak valid (401 Unauthorized) demi keamanan akun
          if (error.response?.statusCode == 401) {
            await AuthSessionStore.removeStoredToken();
          }
          handler.next(error);
        },
      ),
    );

    // Authenticated requests must not print JWT headers or private response data.
  }
}

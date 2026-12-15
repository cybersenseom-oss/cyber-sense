import 'package:dio/dio.dart';

import '../constants/app_config.dart';
import '../storage/token_store.dart';
import 'api_exception.dart';
import 'device_label.dart';
import 'vps_http.dart';

class ApiClient {
  ApiClient(this.tokens, {String? baseUrl, this.onSessionExpired}) {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          'User-Agent': 'CyberSense/1.0',
        },
      ),
    );
    bindVpsHttp(dio);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['X-Device-Name'] = deviceLabel();
          if (options.extra['skipAuth'] != true) {
            final access = await tokens.readAccess();
            if (access != null && access.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $access';
            } else {
              final guest = readGuestToken?.call();
              if (guest != null && guest.isNotEmpty) {
                options.headers['Authorization'] = 'Guest $guest';
              }
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final skip = error.requestOptions.extra['skipAuth'] == true;
          final retried = error.requestOptions.extra['retried'] == true;
          final authorization = error.requestOptions.headers['Authorization']?.toString() ?? '';
          if (status == 401 && authorization.startsWith('Guest ')) {
            await onGuestExpired?.call();
            handler.next(error);
            return;
          }
          if (status == 401 && !skip && !retried) {
            final refreshed = await _refresh();
            if (refreshed) {
              final request = error.requestOptions;
              request.extra['retried'] = true;
              request.headers['Authorization'] = 'Bearer ${await tokens.readAccess()}';
              try {
                final response = await dio.fetch<dynamic>(request);
                handler.resolve(response);
                return;
              } catch (_) {
                handler.next(error);
                return;
              }
            }
            await tokens.clear();
            await onSessionExpired?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final ActiveTokenStore tokens;
  late final Dio dio;
  Future<void> Function()? onSessionExpired;
  Future<void> Function()? onGuestExpired;
  String? Function()? readGuestToken;
  bool _refreshing = false;

  Future<bool> _refresh() async {
    if (_refreshing) return false;
    _refreshing = true;
    try {
      final refresh = await tokens.readRefresh();
      if (refresh == null || refresh.isEmpty) return false;
      final response = await dio.post<dynamic>(
        '/auth/refresh',
        data: {'refresh_token': refresh},
        options: Options(extra: {'skipAuth': true}),
      );
      final data = _asJsonMap(response.data);
      final access = data['access_token']?.toString() ?? '';
      final nextRefresh = data['refresh_token']?.toString() ?? '';
      if (access.isEmpty || nextRefresh.isEmpty) return false;
      await tokens.save(access: access, refresh: nextRefresh);
      return true;
    } catch (_) {
      return false;
    } finally {
      _refreshing = false;
    }
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {bool auth = true, Map<String, dynamic>? headers, Map<String, dynamic>? query}) {
    return _send(() => dio.post<dynamic>(path, data: body, queryParameters: query, options: Options(headers: headers, extra: {'skipAuth': !auth})));
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) {
    return _send(() => dio.patch<dynamic>(path, data: body));
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) {
    return _send(() => dio.get<dynamic>(path, queryParameters: query));
  }

  Future<void> delete(String path) async {
    try {
      await dio.delete<void>(path);
    } on DioException catch (error) {
      throw parseDio(error);
    }
  }

  /// POST that allows empty/204 responses (e.g. admin erase).
  Future<void> postEmpty(String path, [Map<String, dynamic>? body]) async {
    try {
      await dio.post<void>(path, data: body ?? const <String, dynamic>{});
    } on DioException catch (error) {
      throw parseDio(error);
    }
  }

  Future<Map<String, dynamic>> _send(Future<Response<dynamic>> Function() run) async {
    try {
      final response = await run();
      if (response.statusCode == 204) return <String, dynamic>{};
      return _asJsonMap(response.data);
    } on DioException catch (error) {
      if (error.response?.statusCode == 204) return <String, dynamic>{};
      throw parseDio(error);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(code: 'SERVER');
    }
  }
}

Map<String, dynamic> _asJsonMap(Object? data) {
  if (data == null) return <String, dynamic>{};
  if (data is String && data.trim().isEmpty) return <String, dynamic>{};
  if (data is Map<String, dynamic>) return data;
  if (data is Map) return Map<String, dynamic>.from(data);
  throw const ApiException(code: 'SERVER');
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

ApiException parseDio(DioException error) {
  final data = error.response?.data;
  if (data is Map && data['detail'] is Map) {
    final detail = Map<String, dynamic>.from(data['detail'] as Map);
    return ApiException(
      code: detail['code']?.toString() ?? 'UNKNOWN',
      message: detail['message']?.toString(),
      status: error.response?.statusCode,
      attemptsLeft: _asInt(detail['remaining_attempts'] ?? detail['attempts_left']),
      retryAfter: _asInt(detail['remaining_lockout_seconds'] ?? detail['remaining_resend_cooldown_seconds'] ?? detail['retry_after']),
      remainingResends: _asInt(detail['remaining_resends']),
    );
  }
  if (data is Map && data['detail'] is List) {
    return ApiException(code: 'VALIDATION', status: error.response?.statusCode);
  }
  if (error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      (error.type == DioExceptionType.unknown && error.response == null)) {
    return const ApiException(code: 'NETWORK');
  }
  final status = error.response?.statusCode;
  if (status == 401) return const ApiException(code: 'UNAUTHORIZED', status: 401);
  if (status == 403) return const ApiException(code: 'FORBIDDEN', status: 403);
  if (status == 424) {
    return ApiException(code: 'WHATSAPP_DELIVERY_FAILED', message: data is Map ? data['message']?.toString() : null, status: 424);
  }
  if (status != null && status >= 500) return ApiException(code: 'SERVER', status: status);
  final code = data is Map ? data['code']?.toString() : null;
  if (code != null && code.isNotEmpty) {
    return ApiException(code: code, message: data is Map ? data['message']?.toString() : null, status: status);
  }
  return ApiException(code: 'UNKNOWN', status: status);
}

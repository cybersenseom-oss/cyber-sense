import 'package:cyber_sense/core/network/api_client.dart';
import 'package:cyber_sense/core/storage/token_store.dart';
import 'package:cyber_sense/state/admin_content_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

ApiClient _clientWith(void Function(RequestOptions, RequestInterceptorHandler) onRequest) {
  final client = ApiClient(ActiveTokenStore(MemoryTokenStore()), baseUrl: 'http://127.0.0.1');
  client.dio.interceptors.insert(
    0,
    InterceptorsWrapper(
      onRequest: (options, handler) {
        onRequest(options, handler);
      },
    ),
  );
  return client;
}

void main() {
  test('offline admin content controller reports offline without crashing', () async {
    final controller = AdminContentController(null);
    await controller.load();
    expect(controller.offline, isTrue);
    expect(controller.error, 'offline');
    expect(controller.tips, isEmpty);
    expect(controller.news, isEmpty);
  });

  test('load maps tips and filters admin news', () async {
    final client = _clientWith((options, handler) {
      if (options.path == '/tips') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {
              'items': [
                {'id': 't1', 'title': 'Tip', 'body': 'Body', 'language': 'en'},
              ],
            },
          ),
        );
        return;
      }
      if (options.path == '/security-news') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {
              'items': [
                {'id': 'n1', 'title': 'Admin', 'content': 'x', 'source_type': 'admin'},
                {'id': 'n2', 'title': 'External', 'content': 'y', 'source_type': 'external'},
              ],
            },
          ),
        );
        return;
      }
      handler.reject(DioException(requestOptions: options, error: 'unexpected ${options.path}'));
    });

    final controller = AdminContentController(client);
    await controller.load();
    expect(controller.offline, isFalse);
    expect(controller.error, isNull);
    expect(controller.tips, hasLength(1));
    expect(controller.tips.first['id'], 't1');
    expect(controller.news, hasLength(1));
    expect(controller.news.first['id'], 'n1');
  });

  test('createTip posts then reloads', () async {
    final calls = <String>[];
    final client = _clientWith((options, handler) {
      calls.add('${options.method} ${options.path}');
      if (options.method == 'POST' && options.path == '/tips') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {'id': 't2'},
          ),
        );
        return;
      }
      if (options.path == '/tips') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {
              'items': [
                {'id': 't2', 'title': 'New', 'body': 'B', 'language': 'en'},
              ],
            },
          ),
        );
        return;
      }
      if (options.path == '/security-news') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {'items': <Map<String, dynamic>>[]},
          ),
        );
        return;
      }
      handler.reject(DioException(requestOptions: options, error: 'unexpected ${options.path}'));
    });

    final controller = AdminContentController(client);
    await controller.createTip(title: 'New', body: 'B', language: 'en');
    expect(calls.first, 'POST /tips');
    expect(controller.tips.single['id'], 't2');
  });

  test('update and delete tip hit expected paths', () async {
    final calls = <String>[];
    final client = _clientWith((options, handler) {
      calls.add('${options.method} ${options.path}');
      if (options.method == 'PATCH' || options.method == 'DELETE') {
        handler.resolve(Response<Map<String, dynamic>>(requestOptions: options, statusCode: 200, data: {}));
        return;
      }
      if (options.path == '/tips') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {'items': <Map<String, dynamic>>[]},
          ),
        );
        return;
      }
      if (options.path == '/security-news') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {'items': <Map<String, dynamic>>[]},
          ),
        );
        return;
      }
      handler.reject(DioException(requestOptions: options, error: 'unexpected ${options.path}'));
    });

    final controller = AdminContentController(client);
    await controller.updateTip(id: 't1', title: 'T', body: 'B', language: 'en');
    await controller.deleteTip('t1', language: 'en');
    expect(calls, containsAll(['PATCH /tips/t1', 'DELETE /tips/t1']));
  });

  test('news CRUD hits expected paths', () async {
    final calls = <String>[];
    final client = _clientWith((options, handler) {
      calls.add('${options.method} ${options.path}');
      if (options.method == 'POST' || options.method == 'PATCH' || options.method == 'DELETE') {
        handler.resolve(Response<Map<String, dynamic>>(requestOptions: options, statusCode: 200, data: {}));
        return;
      }
      if (options.path == '/tips') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {'items': <Map<String, dynamic>>[]},
          ),
        );
        return;
      }
      if (options.path == '/security-news') {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {'items': <Map<String, dynamic>>[]},
          ),
        );
        return;
      }
      handler.reject(DioException(requestOptions: options, error: 'unexpected ${options.path}'));
    });

    final controller = AdminContentController(client);
    await controller.createNews(title: 'N', content: 'C');
    await controller.updateNews(id: 'n1', title: 'N2', content: 'C2');
    await controller.deleteNews('n1');
    expect(calls, containsAll(['POST /security-news', 'PATCH /security-news/n1', 'DELETE /security-news/n1']));
  });
}

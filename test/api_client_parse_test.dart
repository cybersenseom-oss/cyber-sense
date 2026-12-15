import 'dart:io';

import 'package:cyber_sense/core/network/api_client.dart';
import 'package:cyber_sense/core/utils/messages.dart';
import 'package:cyber_sense/core/localization/generated/app_localizations_en.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DioException response(int status, Object? data) {
    final options = RequestOptions(path: '/auth/register');
    return DioException(
      requestOptions: options,
      response: Response(requestOptions: options, statusCode: status, data: data),
      type: DioExceptionType.badResponse,
    );
  }

  test('424 WhatsApp JSON maps to the send-failed copy', () {
    final parsed = parseDio(
      response(424, {
        'detail': {'code': 'WHATSAPP_DELIVERY_FAILED', 'message': 'The code could not be sent. Try again.'},
      }),
    );
    expect(parsed.code, 'WHATSAPP_DELIVERY_FAILED');
    expect(messageFor(SEn(), parsed), 'The code could not be sent. Try again.');
  });

  test('424 without a detail map still maps to send-failed', () {
    final parsed = parseDio(response(424, 'blocked'));
    expect(parsed.code, 'WHATSAPP_DELIVERY_FAILED');
  });

  test('unknown Dio errors without a response are treated as network errors', () {
    final parsed = parseDio(
      DioException(
        requestOptions: RequestOptions(path: '/auth/register'),
        type: DioExceptionType.unknown,
        error: const SocketException('broken pipe'),
      ),
    );
    expect(parsed.code, 'NETWORK');
  });
}

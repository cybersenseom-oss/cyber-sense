import 'package:cyber_sense/core/constants/app_config.dart';
import 'package:cyber_sense/core/network/api_client.dart';
import 'package:cyber_sense/core/network/api_exception.dart';
import 'package:cyber_sense/core/network/device_label.dart';
import 'package:cyber_sense/core/storage/token_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('live register from the iOS HTTP stack', (tester) async {
    debugPrint('probe mock=${AppConfig.useMock} device=${deviceLabel()} url=${AppConfig.apiBaseUrl}');
    final stamp = DateTime.now().millisecondsSinceEpoch.toString();
    final body = {
      'full_name': 'Test User',
      'email': 'cstest${stamp.substring(stamp.length - 8)}@gmail.com',
      'country_code': '+968',
      'phone': '7111${stamp.substring(stamp.length - 4)}',
      'password': 'TestUser#23',
      'device_name': deviceLabel(),
    };

    final api = ApiClient(ActiveTokenStore(MemoryTokenStore()));
    try {
      final json = await api.post('/auth/register', body, auth: false);
      debugPrint('api client keys=${json.keys.toList()} purpose=${json['purpose']}');
    } on ApiException catch (error) {
      debugPrint('api client ${error.code} status=${error.status} message=${error.message}');
      if (error.code != 'WHATSAPP_DELIVERY_FAILED') {
        fail('register failed: ${error.code} ${error.status}');
      }
    } catch (error) {
      debugPrint('api client other $error');
      fail('register failed: $error');
    }
  });
}

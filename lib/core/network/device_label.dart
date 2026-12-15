import 'dart:io';

import 'package:flutter/foundation.dart';

String deviceLabel() {
  if (kIsWeb) return 'Web';
  try {
    final version = Platform.operatingSystemVersion.split(RegExp(r'[^A-Za-z0-9]+')).firstWhere(
      (part) => part.isNotEmpty,
      orElse: () => 'device',
    );
    final os = switch (Platform.operatingSystem) {
      'ios' => 'iOS',
      'android' => 'Android',
      'macos' => 'macOS',
      _ => Platform.operatingSystem.replaceAll(RegExp(r'[^A-Za-z0-9]'), ''),
    };
    final label = '$os $version'.trim();
    return label.isEmpty ? 'Unknown device' : label;
  } catch (_) {
    return 'Unknown device';
  }
}

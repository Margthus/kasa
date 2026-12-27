import 'dart:io';

import 'package:flutter/services.dart';

class NativeKiwixServerInfo {
  const NativeKiwixServerInfo({
    required this.contentUrl,
    required this.rootUrl,
    required this.port,
    required this.title,
  });

  final Uri contentUrl;
  final Uri rootUrl;
  final int port;
  final String title;
}

/// Android native C++ `libkiwix` sunucu köprüsü.
class NativeKiwixService {
  static const _channel = MethodChannel('com.example.kasa/kiwix');

  bool get isSupported => Platform.isAndroid;

  Future<NativeKiwixServerInfo?> startZimServer(String zimPath) async {
    if (!isSupported) return null;
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'startZimServer',
      {'zimPath': zimPath},
    );
    if (raw == null) return null;

    final url = raw['url'] as String?;
    final rootUrl = raw['rootUrl'] as String?;
    final port = (raw['port'] as num?)?.toInt();
    if (url == null || rootUrl == null || port == null) return null;

    return NativeKiwixServerInfo(
      contentUrl: Uri.parse(url),
      rootUrl: Uri.parse(rootUrl),
      port: port,
      title: (raw['title'] as String?) ?? '',
    );
  }

  Future<void> stopZimServer() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<dynamic>('stopZimServer');
    } catch (_) {
      // Kapanışta sessizce yoksay.
    }
  }
}

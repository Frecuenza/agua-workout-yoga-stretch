import 'dart:convert';
import 'dart:io';

import '../app_info.dart';
import 'update_service.dart';

UpdateService createUpdateService() => IoUpdateService();

class IoUpdateService implements UpdateService {
  IoUpdateService({HttpClient? client}) : _client = client ?? HttpClient();
  final HttpClient _client;

  @override
  Future<UpdateInfo?> check({required String manifestUrl}) async {
    final uri = Uri.tryParse(manifestUrl);
    if (uri == null || uri.scheme != 'https') return null;
    try {
      _client.connectionTimeout = const Duration(seconds: 10);
      final request = await _client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != 200) return null;
      final body = await response.transform(utf8.decoder).join();
      final json = (jsonDecode(body) as Map).cast<String, dynamic>();
      final info = UpdateInfo.fromJson(json);
      return info.isNewerThanCurrent ? info : null;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}

import '../app_info.dart';
import 'update_service_stub.dart'
    if (dart.library.io) 'update_service_io.dart'
    if (dart.library.js_interop) 'update_service_web.dart'
    as impl;

class UpdateInfo {
  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String notes;
  final String sha256;

  const UpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    required this.notes,
    required this.sha256,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> json) {
    return UpdateInfo(
      versionCode: (json['versionCode'] as num?)?.toInt() ?? 0,
      versionName: (json['versionName'] as String?) ?? '',
      apkUrl: (json['apkUrl'] as String?) ?? (json['url'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? (json['changelog'] as String?) ?? '',
      sha256: (json['sha256'] as String?) ?? '',
    );
  }

  bool get isNewerThanCurrent => versionCode > AppInfo.versionCode;
}

/// Comprueba actualizaciones descargando un JSON desde una URL configurable.
/// No instala APKs; solo informa y abre la URL de descarga en el navegador.
abstract class UpdateService {
  factory UpdateService() => impl.createUpdateService();

  Future<UpdateInfo?> check({required String manifestUrl});
  void dispose();
}

import 'update_service.dart';

UpdateService createUpdateService() => WebUpdateService();

class WebUpdateService implements UpdateService {
  @override
  Future<UpdateInfo?> check({required String manifestUrl}) async => null;

  @override
  void dispose() {}
}

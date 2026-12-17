import 'package:get/get.dart';

import '../../core/database/database_helper.dart';
import '../../core/network/connectivity_service.dart';
import '../../data/datasources/local/visit_local_datasource.dart';
import '../../data/datasources/remote/fake_visit_remote_data_source.dart';
import '../../data/repositories/visit_repository.dart';
import '../../services/sync_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DatabaseHelper>(() => DatabaseHelper.instance, fenix: true);
    Get.lazyPut<VisitLocalDataSource>(
      () => VisitLocalDataSource(databaseHelper: Get.find<DatabaseHelper>()),
      fenix: true,
    );
    Get.lazyPut<VisitRepository>(
      () => VisitRepository(Get.find<VisitLocalDataSource>()),
      fenix: true,
    );
    Get.put<ConnectivityService>(ConnectivityService(), permanent: true);
    Get.put<FakeVisitRemoteDataSource>(
      FakeVisitRemoteDataSource(),
      permanent: true,
    );
    Get.put<SyncService>(
      SyncService(
        repository: Get.find<VisitRepository>(),
        remoteDataSource: Get.find<FakeVisitRemoteDataSource>(),
        connectivityService: Get.find<ConnectivityService>(),
      ),
      permanent: true,
    );
  }
}

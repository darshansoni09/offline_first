import 'package:get/get.dart';

import '../../../data/repositories/visit_repository.dart';
import '../../../services/sync_service.dart';
import '../controllers/visit_controller.dart';

class VisitBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<VisitController>(
      () => VisitController(
        Get.find<VisitRepository>(),
        Get.find<SyncService>(),
      ),
    );
  }
}

import 'package:get/get.dart';

import '../../../data/models/visit_model.dart';
import '../../../data/repositories/visit_repository.dart';
import '../../../services/sync_service.dart';

class VisitController extends GetxController {
  VisitController(this._repository, this._syncService);

  final VisitRepository _repository;
  final SyncService _syncService;

  final RxList<VisitModel> visits = <VisitModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxnString errorMessage = RxnString();
  Worker? _syncRevisionWorker;

  @override
  void onInit() {
    super.onInit();
    _syncRevisionWorker = ever<int>(
      _syncService.syncRevision,
      (_) => loadVisits(),
    );
  }

  Future<void> loadVisits() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      visits.assignAll(await _repository.getTodayVisits());
    } catch (_) {
      errorMessage.value = 'Could not load today’s visits. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> addVisit({
    required String shopName,
    required String outcome,
    String? note,
  }) async {
    final normalizedShopName = shopName.trim();
    final normalizedOutcome = outcome.trim();
    if (normalizedShopName.isEmpty) {
      errorMessage.value = 'Enter a shop name.';
      return false;
    }
    if (normalizedOutcome.isEmpty) {
      errorMessage.value = 'Choose an outcome.';
      return false;
    }
    if (isSaving.value) return false;

    errorMessage.value = null;
    isSaving.value = true;
    try {
      await _repository.addVisit(
        VisitModel(
          shopName: normalizedShopName,
          outcome: normalizedOutcome,
          note: note?.trim().isEmpty ?? true ? null : note!.trim(),
          createdAt: DateTime.now(),
        ),
      );
      await _syncService.syncPendingVisits();
      await loadVisits();
      return true;
    } catch (_) {
      errorMessage.value = 'Could not save this visit. Please try again.';
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    _syncRevisionWorker?.dispose();
    super.onClose();
  }
}

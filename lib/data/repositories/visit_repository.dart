import '../datasources/local/visit_local_datasource.dart';
import '../models/visit_model.dart';

class VisitRepository {
  VisitRepository(this._localDataSource);

  final VisitLocalDataSource _localDataSource;

  Future<void> addVisit(VisitModel visit) =>
      _localDataSource.insertVisit(visit);

  Future<List<VisitModel>> getTodayVisits({DateTime? now}) =>
      _localDataSource.getTodayVisits(now: now);

  Future<List<VisitModel>> getPendingVisits() =>
      _localDataSource.getPendingVisits();

  Future<List<VisitModel>> getAllVisits() => _localDataSource.getAllVisits();

  Future<void> updateSyncStatus(String id, bool isSynced) async {
    await _localDataSource.updateSyncStatus(id, isSynced);
  }
}

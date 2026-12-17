import 'dart:async';

import '../../models/visit_model.dart';

class FakeRemoteUploadException implements Exception {
  const FakeRemoteUploadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// In-memory assignment endpoint; acceptance here does not prove real-server delivery.
class FakeVisitRemoteDataSource {
  FakeVisitRemoteDataSource({
    this.uploadDelay = const Duration(milliseconds: 350),
    bool failUploads = false,
  }) : _failUploads = failUploads;

  final Duration uploadDelay;
  final Map<String, VisitModel> _receivedById = {};
  bool _failUploads;

  bool get failUploads => _failUploads;

  List<VisitModel> get receivedVisits =>
      List<VisitModel>.unmodifiable(_receivedById.values);

  void setFailureMode(bool shouldFail) {
    _failUploads = shouldFail;
  }

  Future<void> uploadVisit(VisitModel visit) async {
    if (uploadDelay > Duration.zero) await Future<void>.delayed(uploadDelay);
    if (_failUploads) {
      throw const FakeRemoteUploadException(
        'The simulated server rejected the visit upload.',
      );
    }

    // Repeated requests with the same visit ID have the same effect as one upload.
    _receivedById.putIfAbsent(visit.id, () => visit);
  }
}

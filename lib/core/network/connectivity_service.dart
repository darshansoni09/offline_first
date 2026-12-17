import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

/// Reports available network interfaces; it does not verify internet access.
class ConnectivityService extends GetxService {
  ConnectivityService({
    Connectivity? connectivity,
    Stream<List<ConnectivityResult>>? connectivityChanges,
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
  }) : _connectivity = connectivity ?? Connectivity(),
       _connectivityChanges = connectivityChanges,
       _checkConnectivity = checkConnectivity;

  final Connectivity _connectivity;
  final Stream<List<ConnectivityResult>>? _connectivityChanges;
  final Future<List<ConnectivityResult>> Function()? _checkConnectivity;
  final RxList<ConnectivityResult> connectionTypes = <ConnectivityResult>[
    ConnectivityResult.none,
  ].obs;
  final RxBool hasNetworkConnection = false.obs;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  int _connectivityRevision = 0;

  bool get isConnectedToNetwork => hasNetworkConnection.value;

  @override
  void onInit() {
    super.onInit();
    _subscription =
        (_connectivityChanges ?? _connectivity.onConnectivityChanged).listen(
          _updateConnectivity,
          onError: (_) => _updateConnectivity(const [ConnectivityResult.none]),
        );
    unawaited(refreshConnectivity());
  }

  Future<void> refreshConnectivity() async {
    final revisionAtStart = _connectivityRevision;
    try {
      final results =
          await (_checkConnectivity?.call() ??
              _connectivity.checkConnectivity());
      if (revisionAtStart != _connectivityRevision) return;
      _updateConnectivity(results);
    } catch (_) {
      if (revisionAtStart != _connectivityRevision) return;
      _updateConnectivity(const [ConnectivityResult.none]);
    }
  }

  void _updateConnectivity(List<ConnectivityResult> results) {
    _connectivityRevision++;
    final types = results.isEmpty ? [ConnectivityResult.none] : results;
    connectionTypes.assignAll(types);
    hasNetworkConnection.value = types.any(
      (result) => result != ConnectivityResult.none,
    );
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}

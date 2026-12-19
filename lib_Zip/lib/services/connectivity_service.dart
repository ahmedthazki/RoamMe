
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  static final Connectivity _connectivity = Connectivity();

  // Check the current network connection.
  static Future<bool> checkConnection() async {
    final results = await _connectivity.checkConnectivity();

    return results.any(
          (result) => result != ConnectivityResult.none,
    );
  }

  // Listen for network connection changes.
  static Stream<bool> get connectionStream {
    return _connectivity.onConnectivityChanged.map(
          (results) => results.any(
            (result) => result != ConnectivityResult.none,
      ),
    );
  }
}

import 'dart:async';
import 'package:dcu_groups/services/server/server.dart';

class ConnectionService {
  ConnectionService._();
  static final ConnectionService instance = ConnectionService._();

  bool _isConnected = true;
  bool get isConnected => _isConnected;

  Timer? _heartbeat;

  Future<void> initialize() async {
    await _checkConnection();
    _heartbeat = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _checkConnection(),
    );
  }

  Future<void> _checkConnection() async {
    try {
      final results = await Future.wait([
        Server.instance.get("/api/test", base: BaseUrl.server),
        Server.instance.get("/local/redirector/status.php?check=1", base: BaseUrl.moodle),
      ]).timeout(const Duration(seconds: 3));

      _isConnected = results.every((r) => r.ok);
    } catch (_) {
      _isConnected = false;
    }
  }

  void dispose() {
    _heartbeat?.cancel();
  }
}

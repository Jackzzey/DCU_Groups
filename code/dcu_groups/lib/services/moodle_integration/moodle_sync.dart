import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:dcu_groups/services/server/server.dart';

class MoodleSyncService {
  final Server server;
  final AuthService auth;

  MoodleSyncService({required this.server, required this.auth});

  Future<MoodleResult<T>> _wrap<T>(
    Future<T> Function() fn, {
    String? name,
  }) async {
    try {
      final data = await fn();
      return MoodleResult<T>(data: data);
    } catch (e) {
      dev.log(
        'Moodle sync failed: $e',
        name: name ?? 'MoodleSync',
        level: 1000,
      );
      return MoodleResult<T>(error: e.toString());
    }
  }

  Future<MoodleResult<Map<String, dynamic>>> verifyTicket(String ticket) async {
    return _wrap<Map<String, dynamic>>(() async {
      final response = await server.get(
        '/local/redirector/api.php?ticket=$ticket',
        base: BaseUrl.moodle,
      );
      if (response.ok && response.data is Map<String, dynamic>) {
        dev.log(
          'Ticket verified. Session established.',
          name: 'MoodleSync',
        );
        return response.data as Map<String, dynamic>;
      }
      throw Exception(response.message ?? 'Invalid ticket response');
    }, name: 'MoodleSync:verifyTicket');
  }

  Future<MoodleResult<void>> syncUserWithMoodle(
    Map<String, dynamic> moodleData,
  ) async {
    return _wrap<void>(() async {
      final serverUser = auth.user;
      if (serverUser == null) {
        dev.log('Aborting: auth.user is null', name: 'MoodleSync');
        return;
      }

      final user = await auth.fetchServerUser(serverUser);
      if (user == null) {
        dev.log('Aborting: fetchServerUser returned null', name: 'MoodleSync');
        return;
      }

      final moodleIdDynamic = moodleData["user"]?["id"];
      dev.log(
        'Raw moodleId from data: $moodleIdDynamic (Type: ${moodleIdDynamic.runtimeType})',
        name: 'MoodleSync',
      );

      int? moodleId;
      if (moodleIdDynamic != null) {
        if (moodleIdDynamic is int) {
          moodleId = moodleIdDynamic;
        } else if (moodleIdDynamic is num) {
          moodleId = moodleIdDynamic.toInt();
        } else {
          moodleId = int.tryParse(moodleIdDynamic.toString());
        }
      }

      if (moodleId == null) {
        dev.log(
          'Aborting: Could not parse a valid moodleId from $moodleIdDynamic',
          name: 'MoodleSync',
        );
        return;
      }

      dev.log(
        'Updating user with moodleId: $moodleId',
        name: 'MoodleSync',
      );
      
      user.moodleId = moodleId;

      final idToken = await auth.getIdToken();

      dev.log(
        'Sending PATCH to /api/users/me/ with body: ${user.toJson()}',
        name: 'MoodleSync',
      );

      final response = await server.patch(
        "/api/users/me/",
        user.toJson(),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        base: BaseUrl.server,
      );

      if (!response.ok) {
        dev.log(
          'PATCH failed. Status: ${response.statusCode}, Message: ${response.message}',
          name: 'MoodleSync',
        );
        throw Exception(response.message ?? 'Failed to patch user');
      }

      dev.log('Sync successful. Updating local notifier.', name: 'MoodleSync');
      auth.serverUserNotifier.updateAcademicInfo(moodleId: moodleId);
    }, name: 'MoodleSync:syncUserWithMoodle');
  }
}

class MoodleSync {
  MoodleSync._();

  static final MoodleSyncService _instance = MoodleSyncService(
    server: Server.instance,
    auth: Auth.instance,
  );

  static MoodleSyncService get instance => _instance;

  static Future<MoodleResult<Map<String, dynamic>>> verifyTicket(
    String ticket,
  ) async {
    return _instance.verifyTicket(ticket);
  }

  static Future<MoodleResult<void>> syncUserWithMoodle(
    Map<String, dynamic> moodleData,
  ) async {
    return _instance.syncUserWithMoodle(moodleData);
  }
}
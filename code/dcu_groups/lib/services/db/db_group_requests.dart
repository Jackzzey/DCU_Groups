import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/services/server/server.dart';

class GroupRequestDatabase {
  static Future<List<GroupJoinRequest>> getGroupJoinRequests({int? groupId}) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final queryParams = groupId != null ? '?group_id=$groupId' : '';

      final response = await Server.instance.get<List<dynamic>>(
        '/api/group-join-requests/$queryParams',
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
        fromJson: (data) => data as List<dynamic>,
      );

      if (response.ok && response.data != null) {
        return response.data!
            .map((json) => GroupJoinRequest.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      return [];
    } catch (e) {
      dev.log('Error fetching group join requests: $e', name: 'GroupRequestDatabase');
      return [];
    }
  }

  static Future<GroupJoinRequest?> createJoinRequest(int groupId, {String message = ''}) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.post<Map<String, dynamic>>(
        '/api/group-join-requests/',
        {
          'group': groupId,
          'message': message,
        },
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
        fromJson: (data) => data as Map<String, dynamic>,
      );

      if (response.ok && response.data != null) {
        return GroupJoinRequest.fromJson(response.data!);
      }

      return null;
    } catch (e) {
      dev.log('Error creating join request: $e', name: 'GroupRequestDatabase');
      return null;
    }
  }

  static Future<bool> approveJoinRequest(int requestId) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.post(
        '/api/group-join-requests/$requestId/approve/',
        {},
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
      );

      return response.ok;
    } catch (e) {
      dev.log('Error approving join request: $e', name: 'GroupRequestDatabase');
      return false;
    }
  }

  static Future<bool> rejectJoinRequest(int requestId) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.post(
        '/api/group-join-requests/$requestId/reject/',
        {},
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
      );

      return response.ok;
    } catch (e) {
      dev.log('Error rejecting join request: $e', name: 'GroupRequestDatabase');
      return false;
    }
  }

  static Future<List<GroupInvitation>> getGroupInvitations({String type = 'received'}) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.get<List<dynamic>>(
        '/api/group-invitations/?type=$type',
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
        fromJson: (data) => data as List<dynamic>,
      );

      if (response.ok && response.data != null) {
        return response.data!
            .map((json) => GroupInvitation.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      return [];
    } catch (e) {
      dev.log('Error fetching group invitations: $e', name: 'GroupRequestDatabase');
      return [];
    }
  }

  static Future<GroupInvitation?> createInvitation(
    String toUserId,
    int groupId, {
    String message = '',
  }) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.post<Map<String, dynamic>>(
        '/api/group-invitations/',
        {
          'to_user': toUserId,
          'group': groupId,
          'message': message,
        },
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
        fromJson: (data) => data as Map<String, dynamic>,
      );

      if (response.ok && response.data != null) {
        return GroupInvitation.fromJson(response.data!);
      }

      return null;
    } catch (e) {
      dev.log('Error creating invitation: $e', name: 'GroupRequestDatabase');
      return null;
    }
  }

  static Future<bool> acceptInvitation(int invitationId) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.post(
        '/api/group-invitations/$invitationId/accept/',
        {},
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
      );

      return response.ok;
    } catch (e) {
      dev.log('Error accepting invitation: $e', name: 'GroupRequestDatabase');
      return false;
    }
  }

  static Future<bool> rejectInvitation(int invitationId) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.post(
        '/api/group-invitations/$invitationId/reject/',
        {},
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
      );

      return response.ok;
    } catch (e) {
      dev.log('Error rejecting invitation: $e', name: 'GroupRequestDatabase');
      return false;
    }
  }
}

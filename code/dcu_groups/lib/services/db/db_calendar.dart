import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/services/server/server.dart';

class CalendarDatabase {
  static Future<List<CalendarEvent>> getGroupEvents(int groupId) async {
    try {
      final token = await Auth.user?.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.get<List<dynamic>>(
        '/api/calendar-events/?group_id=$groupId',
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
        fromJson: (data) => data as List<dynamic>,
      );

      if (response.ok && response.data != null) {
        return response.data!
            .map((json) => CalendarEvent.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      return [];
    } catch (e) {
      dev.log('Error fetching calendar events: $e', name: 'CalendarDatabase');
      return [];
    }
  }

  static Future<CalendarEvent?> createEvent(CalendarEvent event) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.post<Map<String, dynamic>>(
        '/api/calendar-events/',
        event.toJson(),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
        fromJson: (data) => data as Map<String, dynamic>,
      );

      if (response.ok && response.data != null) {
        return CalendarEvent.fromJson(response.data!);
      }

      return null;
    } catch (e) {
      dev.log('Error creating calendar event: $e', name: 'CalendarDatabase');
      return null;
    }
  }

  static Future<CalendarEvent?> updateEvent(CalendarEvent event) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      if (event.id == null) {
        throw Exception('Event ID is required for update');
      }

      final response = await Server.instance.put<Map<String, dynamic>>(
        '/api/calendar-events/${event.id}/',
        event.toJson(),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
        fromJson: (data) => data as Map<String, dynamic>,
      );

      if (response.ok && response.data != null) {
        return CalendarEvent.fromJson(response.data!);
      }

      return null;
    } catch (e) {
      dev.log('Error updating calendar event: $e', name: 'CalendarDatabase');
      return null;
    }
  }

  static Future<bool> deleteEvent(int eventId) async {
    try {
      final token = await Auth.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await Server.instance.delete(
        '/api/calendar-events/$eventId/',
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        base: BaseUrl.server,
      );

      return response.ok;
    } catch (e) {
      dev.log('Error deleting calendar event: $e', name: 'CalendarDatabase');
      return false;
    }
  }
}

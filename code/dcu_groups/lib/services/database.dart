import 'server.dart';

class Database {
  Database._internal();

  static final Database _instance = Database._internal();

  static Database get instance => _instance;

  final Server _server = Server.instance;

  // Fetch all users (these are possible solutions)
  // Future<List<Map<String, dynamic>>> getUsers() async {
  //   final data = await _server.get('/users/', );
  //   return (data as List).map((e) => e as Map<String, dynamic>).toList();
  // }

  // Create a new user
  Future<Map<String, dynamic>> createUser(Map<String, dynamic> userData) async {
    return await _server.post('/users/', userData);
  }

  // Update a user
  Future<Map<String, dynamic>> updateUser(
    int id,
    Map<String, dynamic> userData,
  ) async {
    return await _server.put('/users/$id/', userData);
  }

  // Delete a user
  Future<void> deleteUser(int id) async {
    await _server.delete('/users/$id/');
  }
}

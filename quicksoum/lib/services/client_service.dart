import '../models/client.dart';
import '../services/database_helper.dart';

class ClientService {
  static final ClientService _instance = ClientService._internal();
  factory ClientService() => _instance;
  ClientService._internal();

  static const String tableName = 'clients';

  // Save a client to database
  Future<int> saveClient(Client client) async {
    // Use the DatabaseHelper insert method
    return await DatabaseHelper.instance.insert(tableName, client.toMap());
  }

  // Get all clients from database
  Future<List<Client>> getAllClients() async {
    final maps = await DatabaseHelper.instance.queryAllRows(tableName);
    return maps.map((map) => Client.fromMap(map)).toList();
  }

  // Get a specific client by ID
  Future<Client?> getClientById(int id) async {
    final map = await DatabaseHelper.instance.queryRow(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (map != null) {
      return Client.fromMap(map);
    }

    return null;
  }

  // Update a client
  Future<int> updateClient(Client client) async {
    if (client.id == null) {
      throw Exception('Client ID cannot be null for update');
    }

    return await DatabaseHelper.instance.update(
      tableName,
      client.toMap(),
      where: 'id = ?',
      whereArgs: [client.id],
    );
  }

  // Delete a client
  Future<int> deleteClient(int id) async {
    return await DatabaseHelper.instance.delete(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Search clients by name or email
  Future<List<Client>> searchClients(String query) async {
    final maps = await DatabaseHelper.instance.queryRows(
      tableName,
      where: 'nom LIKE ? OR email LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'nom ASC',
    );

    return maps.map((map) => Client.fromMap(map)).toList();
  }

  // Get clients count
  Future<int> getClientsCount() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $tableName',
    );
    return result.first['count'] as int;
  }

  // Check if email exists (for validation)
  Future<bool> emailExists(String email, {int? excludeId}) async {
    String whereClause = 'email = ?';
    List<dynamic> whereArgs = [email];

    if (excludeId != null) {
      whereClause += ' AND id != ?';
      whereArgs.add(excludeId);
    }

    final maps = await DatabaseHelper.instance.queryRows(
      tableName,
      where: whereClause,
      whereArgs: whereArgs,
    );

    return maps.isNotEmpty;
  }

  // Get clients for a specific user
  Future<List<Client>> getClientsByUserId(int userId) async {
    final maps = await DatabaseHelper.instance.queryRows(
      tableName,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'nom ASC',
    );

    return maps.map((map) => Client.fromMap(map)).toList();
  }
}

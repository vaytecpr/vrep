import 'package:mysql_client/mysql_client.dart';
import 'dart:developer';
import 'db_config.dart';

class MySQLDirectService {
  // Patrón Singleton para acceder desde cualquier lugar
  static final MySQLDirectService _instance = MySQLDirectService._internal();
  factory MySQLDirectService() => _instance;
  MySQLDirectService._internal();

  MySQLConnection? _connection;
  Future<void>? _connectFuture;

  Future<void> connect() async {
    // Si ya está conectado, no hacemos nada
    if (_connection != null && _connection!.connected) return;
    
    // Si ya hay un proceso de conexión en marcha, esperamos a ese
    if (_connectFuture != null) return _connectFuture;

    _connectFuture = _establishConnection();
    return _connectFuture;
  }

  Future<void> _establishConnection() async {
    try {
      _connection = await MySQLConnection.createConnection(
        host: DbConfig.mysqlHost,
        port: DbConfig.mysqlPort,
        userName: DbConfig.mysqlUser,
        password: DbConfig.mysqlPassword,
        databaseName: DbConfig.mysqlDatabase,
        secure: DbConfig.mysqlSecure,
      );
      await _connection!.connect().timeout(const Duration(seconds: 10));
      log("Conexión directa a MySQL establecida.");
    } catch (e) {
      log("Fallo de conexión MySQL: $e");
      _connectFuture = null; // Permitir reintento si falló
      rethrow;
    }
  }

  /// Ejecuta una consulta y devuelve una lista de Mapas (como lo hacía la API)
  Future<List<Map<String, dynamic>>> query(String sql, [Map<String, dynamic>? params]) async {
    try {
      if (_connection == null || !_connection!.connected) {
        await connect();
      }

      final result = await _connection!.execute(sql, params);
      
      // Convertimos las filas del set de resultados a una lista de mapas
      List<Map<String, dynamic>> rows = [];
      for (final row in result.rows) {
        rows.add(row.assoc());
      }
      return rows;
    } catch (e) {
      log("Error en la consulta: $e");
      rethrow; // Relanzar la excepción para que el FutureBuilder la capture
    }
  }

  /// Ejecuta una sentencia (INSERT, UPDATE, DELETE)
  Future<IResultSet> execute(String sql, [Map<String, dynamic>? params]) async {
    if (_connection == null || !_connection!.connected) await connect();
    return await _connection!.execute(sql, params);
  }

  Future<void> close() async {
    await _connection?.close();
  }
}
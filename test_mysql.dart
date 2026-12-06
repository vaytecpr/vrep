import 'package:mysql_client/mysql_client.dart';

Future<void> main() async {
  try {
    final conn = await MySQLConnection.createConnection(
      host: 'localhost',
      port: 3306,
      userName: 'root',
      password: '1234',
      databaseName: 'vtdb', // intentaremos con y sin base de datos
      secure: false,
    );
    await conn.connect();
    await conn.close();
  } catch (e) {}
}

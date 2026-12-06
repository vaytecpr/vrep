class DbConfig {
  // Alternar entre entorno de desarrollo y producción usando --dart-define
  static const bool useLocalServer = bool.fromEnvironment('USE_LOCAL_SERVER', defaultValue: false);

  // En Windows usamos localhost directamente para el servidor local
  static const String _localUrl = "http://127.0.0.1/repsystem_api/v1";
  static const String _prodUrl = "https://api.vaytec.com/v1";

  // Configuración para conexión directa MySQL desde variables de entorno
  // Provee valores con `--dart-define=KEY=value` al ejecutar o compilar
  static const String mysqlHost = String.fromEnvironment(
    'MYSQL_HOST',
    defaultValue: useLocalServer ? '127.0.0.1' : 'localhost',
  );

  static const int mysqlPort = int.fromEnvironment('MYSQL_PORT', defaultValue: 3306);

  static const String mysqlUser = String.fromEnvironment(
    'MYSQL_USER',
    defaultValue: 'root',
  );

  static const String mysqlPassword = String.fromEnvironment(
    'MYSQL_PASSWORD',
    defaultValue: useLocalServer ? '1234' : '',
  );

  static const String mysqlDatabase = String.fromEnvironment(
    'MYSQL_DATABASE',
    defaultValue: 'vtdb',
  );

  // MySQL 8 requiere secure: true para el plugin caching_sha2_password
  static const bool mysqlSecure = bool.fromEnvironment('MYSQL_SECURE', defaultValue: false);

  static String get baseUrl => useLocalServer ? _localUrl : _prodUrl;

  // Dirección del servidor de imágenes
  static const String imageServerUrl = "http://127.0.0.1:3000";

  static const Map<String, String> headers = {
    "Content-Type": "application/json",
    "Accept": "application/json",
  };
}
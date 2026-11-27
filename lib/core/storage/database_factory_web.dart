import 'package:sembast_web/sembast_web.dart';

Future<Database> openPlatformDatabase(String dbName) {
  return databaseFactoryWeb.openDatabase(dbName);
}

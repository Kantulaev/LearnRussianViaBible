import 'package:sembast/sembast.dart';

import 'database_factory_stub.dart'
    if (dart.library.io) 'database_factory_io.dart'
    if (dart.library.js_interop) 'database_factory_web.dart';

/// Opens a cross-platform Sembast [Database] across Android, iOS, macOS, Windows, and Web.
Future<Database> openAppSembastDatabase(String dbName) =>
    openPlatformDatabase(dbName);

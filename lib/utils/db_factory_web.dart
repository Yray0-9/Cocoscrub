import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

Future<void> initDbFactory() async {
  // Set the Web database factory for sqflite on web
  databaseFactory = databaseFactoryFfiWeb;
}

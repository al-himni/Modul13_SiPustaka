import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
class LocalDatabase {
  LocalDatabase._(); static final instance=LocalDatabase._(); Database? _db;
  Future<Database> get database async {
    if(_db!=null)return _db!;
    final file=kIsWeb?'sipustaka_mod13.db':path.join(await getDatabasesPath(),'sipustaka_mod13.db');
    _db=await openDatabase(file,version:1,onCreate:(db,v)async{
      await db.execute('CREATE TABLE session (id INTEGER PRIMARY KEY CHECK(id=1), token TEXT, user_json TEXT)');
      await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)');
      await db.execute('CREATE TABLE books (id INTEGER PRIMARY KEY, data TEXT NOT NULL)');
      await db.execute('CREATE TABLE loans (id INTEGER PRIMARY KEY, data TEXT NOT NULL)');
    }); return _db!;
  }
  Future<void> saveSession(String token,String? userJson) async => (await database).insert('session',{'id':1,'token':token,'user_json':userJson??'{}'},conflictAlgorithm:ConflictAlgorithm.replace);
  Future<Map<String,Object?>?> getSession() async {final r=await (await database).query('session',where:'id=1',limit:1);return r.isEmpty?null:r.first;}
  Future<void> clearSession() async => (await database).delete('session');
  Future<void> setSetting(String k,String v) async => (await database).insert('settings',{'key':k,'value':v},conflictAlgorithm:ConflictAlgorithm.replace);
  Future<String?> getSetting(String k) async {final r=await (await database).query('settings',where:'key=?',whereArgs:[k],limit:1);return r.isEmpty?null:r.first['value'] as String?;}
  Future<void> cacheBooks(List<Map<String,dynamic>> values) async => _cache('books',values);
  Future<void> cacheLoans(List<Map<String,dynamic>> values) async => _cache('loans',values);
  Future<List<Map<String,dynamic>>> getBooks() async => _read('books');
  Future<List<Map<String,dynamic>>> getLoans() async => _read('loans');
  Future<void> _cache(String table,List<Map<String,dynamic>> values) async {final db=await database;await db.transaction((t)async{await t.delete(table);final b=t.batch();for(final v in values){b.insert(table,{'id':v['id'],'data':jsonEncode(v)},conflictAlgorithm:ConflictAlgorithm.replace);}await b.commit(noResult:true);});}
  Future<List<Map<String,dynamic>>> _read(String table) async {final r=await (await database).query(table,orderBy:'id DESC');return r.map((e)=>Map<String,dynamic>.from(jsonDecode(e['data'] as String) as Map)).toList();}
}

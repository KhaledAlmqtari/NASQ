import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:finance_departments/core/database/tables/db_schema.dart';

/// مدير الاتصال بقاعدة البيانات المحلية المشفرة (SQLCipher) وإدارة مفتاح التشفير.
///
/// يحفظ مفتاح قاعدة البيانات في مخزن المفاتيح الآمن للجهاز (Android Keystore)
/// ويوفر معاملات ذرية (`runInTransaction`) لضمان عدم حدوث كتابة جزئية في العمليات المالية.
class AppDatabase {
  AppDatabase._(this._db);

  static const String _dbFileName = 'jamiyatuna_secure.db';
  static const String _dbKeyStorageKey = 'jamiyatuna_sqlcipher_key_v1';

  final Database _db;

  /// الوصول للنسخة المفتوحة من قاعدة البيانات (لطبقة Data فقط)
  Database get raw => _db;

  /// فتح قاعدة البيانات المشفرة على الجهاز وتنفيذ الترحيلات اللازمة
  static Future<AppDatabase> openEncrypted({
    FlutterSecureStorage? secureStorage,
  }) async {
    final storage = secureStorage ?? const FlutterSecureStorage();
    var encryptionKey = await storage.read(key: _dbKeyStorageKey);
    if (encryptionKey == null || encryptionKey.isEmpty) {
      final random = Random.secure();
      final bytes = List<int>.generate(32, (_) => random.nextInt(256));
      encryptionKey = base64UrlEncode(bytes);
      await storage.write(key: _dbKeyStorageKey, value: encryptionKey);
    }

    final dbPath = await getDatabasesPath();
    final fullPath = '$dbPath/$_dbFileName';

    final db = await openDatabase(
      fullPath,
      password: encryptionKey,
      version: DbSchema.currentVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        for (final statement in DbSchema.createStatements) {
          await db.execute(statement);
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // مساحة مخصصة لترحيلات الإصدارات المستقبلية بشكل حتمي وآمن
      },
    );

    return AppDatabase._(db);
  }

  /// تغليف قاعدة بيانات جاهزة (يُستخدم في اختبارات الوحدات والتكامل بـ inMemoryDatabasePath)
  factory AppDatabase.fromExisting(Database db) => AppDatabase._(db);

  /// تنفيذ مجموعة عمليات مترابطة داخل معاملة ذرية واحدة (Atomic Transaction)
  Future<T> runInTransaction<T>(Future<T> Function(Transaction txn) action) {
    return _db.transaction(action);
  }

  /// إغلاق قاعدة البيانات بأمان
  Future<void> close() => _db.close();
}

import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../logic/backup_codec.dart';
import '../models/records.dart';
import 'seed.dart';

class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;
  static AppDatabase? _instance;

  static Future<AppDatabase> open() async {
    if (_instance != null) return _instance!;
    final path = p.join(await getDatabasesPath(), 'duekeep.db');
    final db = await openDatabase(
      path,
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createProviders(db);
          await _removeUntouchedExamples(db);
        }
      },
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE lines (id TEXT PRIMARY KEY, json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE subscriptions (id TEXT PRIMARY KEY, json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
        await _createProviders(db);
      },
    );
    return _instance = AppDatabase._(db);
  }

  static Future<void> _createProviders(Database db) {
    return db.execute(
      'CREATE TABLE IF NOT EXISTS providers (id TEXT PRIMARY KEY, json TEXT NOT NULL)',
    );
  }

  /// 1.0.0 and 1.0.1 created two example subscriptions on first launch. Remove
  /// them on upgrade, but only while they are still the untouched examples.
  static Future<void> _removeUntouchedExamples(Database db) async {
    for (final id in legacySeedIds) {
      final rows = await db.query(
        'subscriptions',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) continue;
      try {
        final json = Map<String, Object?>.from(
          jsonDecode(rows.first['json']! as String) as Map,
        );
        final untouched =
            ((json['notes'] as String?) ?? '').startsWith('Example.') &&
            ((json['amount'] as num?) ?? 0) == 0 &&
            ((json['account'] as String?) ?? '').isEmpty;
        if (untouched) {
          await db.delete('subscriptions', where: 'id = ?', whereArgs: [id]);
        }
      } catch (_) {
        // Leave anything unreadable alone.
      }
    }
  }

  Future<List<MobileLine>> lines() async {
    final rows = await _db.query('lines', orderBy: 'id');
    return [
      for (final row in rows)
        MobileLine.fromJson(
          Map<String, Object?>.from(jsonDecode(row['json']! as String) as Map),
        ),
    ];
  }

  Future<List<TrackedSub>> subscriptions() async {
    final rows = await _db.query('subscriptions', orderBy: 'id');
    return [
      for (final row in rows)
        TrackedSub.fromJson(
          Map<String, Object?>.from(jsonDecode(row['json']! as String) as Map),
        ),
    ];
  }

  Future<List<ProviderRecord>> providers() async {
    final rows = await _db.query('providers');
    final list = [
      for (final row in rows)
        ProviderRecord.fromJson(
          Map<String, Object?>.from(jsonDecode(row['json']! as String) as Map),
        ),
    ];
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<void> upsertProvider(ProviderRecord provider) {
    return _db.insert('providers', {
      'id': provider.id,
      'json': jsonEncode(provider.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteProvider(String id) {
    return _db.delete('providers', where: 'id = ?', whereArgs: [id]);
  }

  Future<String?> flag(String key) async {
    final rows = await _db.query('meta', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setFlag(String key, String value) async {
    await _db.insert('meta', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<AppSettings> settings() async {
    final raw = await flag('settings');
    if (raw == null) return AppSettings.initial();
    return AppSettings.fromJson(
      Map<String, Object?>.from(jsonDecode(raw) as Map),
    );
  }

  Future<void> saveSettings(AppSettings settings) {
    return setFlag('settings', jsonEncode(settings.toJson()));
  }

  Future<void> upsertLine(MobileLine line) {
    return _db.insert('lines', {
      'id': line.id,
      'json': jsonEncode(line.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteLine(String id) {
    return _db.delete('lines', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> upsertSubscription(TrackedSub sub) {
    return _db.insert('subscriptions', {
      'id': sub.id,
      'json': jsonEncode(sub.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteSubscription(String id) {
    return _db.delete('subscriptions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceAll({
    required List<MobileLine> lines,
    required List<TrackedSub> subscriptions,
    required AppSettings settings,
    List<ProviderRecord>? providers,
  }) async {
    await _db.transaction((txn) async {
      await txn.delete('lines');
      await txn.delete('subscriptions');
      if (providers != null) {
        await txn.delete('providers');
        for (final provider in providers) {
          await txn.insert('providers', {
            'id': provider.id,
            'json': jsonEncode(provider.toJson()),
          });
        }
      }
      for (final line in lines) {
        await txn.insert('lines', {
          'id': line.id,
          'json': jsonEncode(line.toJson()),
        });
      }
      for (final sub in subscriptions) {
        await txn.insert('subscriptions', {
          'id': sub.id,
          'json': jsonEncode(sub.toJson()),
        });
      }
      await txn.insert('meta', {
        'key': 'settings',
        'value': jsonEncode(settings.toJson()),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('meta', {
        'key': 'seeded',
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }
}

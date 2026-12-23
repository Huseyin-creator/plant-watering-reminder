import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Uygulamanın yerel SQLite veritabanı.
/// Veriler telefonda tutulur; sunucu ya da internet bağlantısı gerekmez.
class Db {
  Db._();

  static Database? _db;
  static const _version =
      2; // 2: demo hesabına daha fazla bitki ve bakım geçmişi

  static Future<Database> get connection async {
    if (_db != null && _db!.isOpen) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'cansuyu.db'),
      version: _version,
      // SQLite'ta yabancı anahtar denetimi varsayılan olarak kapalıdır, açıyoruz
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        final batch = db.batch();
        for (final sql in _schema) {
          batch.execute(sql);
        }
        _seedSpecies(batch);
        await batch.commit(noResult: true);
        await _seedDemo(db);
      },
      // Uygulama güncellenince eski veritabanı silinmez; demo verisi tamamlanır
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await _seedDemo(db);
      },
    );
    return _db!;
  }

  /// Tarihler ISO-8601 metin olarak saklanır (SQLite'ta ayrı bir tarih tipi yok).
  static String day(DateTime d) =>
      DateTime(d.year, d.month, d.day).toIso8601String().substring(0, 10);

  static const _schema = [
    '''
    CREATE TABLE users (
      id            INTEGER PRIMARY KEY AUTOINCREMENT,
      full_name     TEXT NOT NULL,
      email         TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      salt          TEXT NOT NULL,
      created_at    TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now'))
    )''',
    '''
    CREATE TABLE plant_species (
      id             INTEGER PRIMARY KEY AUTOINCREMENT,
      name           TEXT NOT NULL UNIQUE,
      water_interval INTEGER NOT NULL CHECK (water_interval > 0),
      light          TEXT NOT NULL,
      tip            TEXT NOT NULL
    )''',
    '''
    CREATE TABLE plants (
      id             INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id        INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      species_id     INTEGER REFERENCES plant_species(id),
      nickname       TEXT NOT NULL,
      location       TEXT,
      water_interval INTEGER NOT NULL CHECK (water_interval > 0),
      last_watered   TEXT NOT NULL,
      created_at     TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now'))
    )''',
    '''
    CREATE TABLE care_logs (
      id        INTEGER PRIMARY KEY AUTOINCREMENT,
      plant_id  INTEGER NOT NULL REFERENCES plants(id) ON DELETE CASCADE,
      care_type TEXT NOT NULL CHECK (care_type IN ('sulama', 'gubre')),
      note      TEXT,
      done_at   TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now'))
    )''',
    'CREATE INDEX idx_plants_user ON plants(user_id)',
    'CREATE INDEX idx_logs_plant ON care_logs(plant_id)',
  ];

  static const _species = [
    (
      'Paşa Kılıcı',
      14,
      'Az ışık',
      'Toprağı tamamen kurumadan sulamayın, fazla su kökü çürütür.',
    ),
    ('Monstera', 7, 'Dolaylı ışık', 'Yapraklarını ayda bir nemli bezle silin.'),
    ('Kaktüs', 21, 'Bol güneş', 'Kışın sulamayı ayda bire düşürün.'),
    (
      'Orkide',
      7,
      'Dolaylı ışık',
      'Saksıyı 10 dakika suya batırıp süzdürerek sulayın.',
    ),
    ('Barış Çiçeği', 5, 'Az ışık', 'Yaprakları düşünce susadığını anlarsınız.'),
    ('Kauçuk', 10, 'Dolaylı ışık', 'Cereyanlı yerden uzak tutun.'),
    ('Aloe Vera', 18, 'Bol güneş', 'Kaktüs toprağında daha iyi büyür.'),
    (
      'Salon Sarmaşığı',
      7,
      'Az ışık',
      'Uzayan dallarını kesip suda köklendirebilirsiniz.',
    ),
    ('Fesleğen', 2, 'Bol güneş', 'Çiçek açmadan tepe uçlarını koparın.'),
    ('Zamioculcas', 14, 'Az ışık', 'Uzun süre susuz kalmaya dayanıklıdır.'),
    ('Sukulent', 14, 'Bol güneş', 'Drenaj delikli saksı kullanın.'),
    ('Begonya', 5, 'Dolaylı ışık', 'Yapraklarına su değdirmeden sulayın.'),
    (
      'Antoryum',
      6,
      'Dolaylı ışık',
      'Nemli ortamı sever, altına çakıllı tabak koyun.',
    ),
    (
      'Sardunya',
      4,
      'Bol güneş',
      'Solan çiçekleri koparmak yeni çiçek açtırır.',
    ),
    ('Diğer', 7, 'Dolaylı ışık', "Toprağın üst 2 cm'si kuruyunca sulayın."),
  ];

  static void _seedSpecies(Batch b) {
    for (final s in _species) {
      b.insert('plant_species', {
        'name': s.$1,
        'water_interval': s.$2,
        'light': s.$3,
        'tip': s.$4,
      });
    }
  }

  /// Sunumda boş ekranla başlamamak için demo hesabı, örnek bitkiler ve
  /// son iki ayın bakım geçmişi. Var olan kayıtlar tekrar eklenmez.
  /// Giriş: huseyin@cansuyu.app / cansuyu123
  static const _demoEmail = 'huseyin@cansuyu.app';

  // (tür id, ad, konum, kaç günde bir, kaç gün önce sulandı, gübre var mı)
  static const _demoPlants = [
    (2, 'Monti', 'Salon', 7, 7, true),
    (9, 'Fesleğen', 'Mutfak penceresi', 2, 3, false),
    (1, 'Paşa', 'Yatak odası', 14, 4, false),
    (4, 'Beyaz Orkide', 'Çalışma masası', 7, 2, true),
    (3, 'Dikenli', 'Pencere önü', 21, 18, false),
    (5, 'Barış', 'Banyo', 5, 5, true),
    (6, 'Kauçuk Ağacı', 'Salon köşesi', 10, 1, true),
    (7, 'Aloe', 'Balkon', 18, 20, false),
    (8, 'Sarmaşık', 'Kitaplık', 7, 6, false),
    (14, 'Sardunya', 'Balkon', 4, 1, true),
  ];

  static Future<void> _seedDemo(Database db) async {
    const salt = 'a1b2c3d4e5f60718';
    final hash = sha256.convert(utf8.encode('${salt}cansuyu123')).toString();
    await db.transaction((tx) async {
      final found = await tx.query(
        'users',
        columns: ['id'],
        where: 'email = ?',
        whereArgs: [_demoEmail],
      );
      final uid = found.isNotEmpty
          ? found.first['id'] as int
          : await tx.insert('users', {
              'full_name': 'Hüseyin Melih Özbek',
              'email': _demoEmail,
              'password_hash': hash,
              'salt': salt,
            });
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      for (final (species, name, loc, every, ago, fertilized) in _demoPlants) {
        final exists = await tx.query(
          'plants',
          columns: ['id'],
          where: 'user_id = ? AND nickname = ?',
          whereArgs: [uid, name],
        );
        if (exists.isNotEmpty) {
          // eski sürümde eklenmiş bitki: geçmişi boşsa doldur
          final id = exists.first['id'] as int;
          final logs = await tx.query(
            'care_logs',
            columns: ['id'],
            where: 'plant_id = ?',
            whereArgs: [id],
            limit: 1,
          );
          if (logs.isNotEmpty) continue;
          final row = await tx.query(
            'plants',
            columns: ['last_watered'],
            where: 'id = ?',
            whereArgs: [id],
          );
          await _seedLogs(
            tx,
            id,
            DateTime.parse(row.first['last_watered'] as String),
            every,
            fertilized,
          );
          continue;
        }
        final last = today.subtract(Duration(days: ago));
        final id = await tx.insert('plants', {
          'user_id': uid,
          'species_id': species,
          'nickname': name,
          'location': loc,
          'water_interval': every,
          'last_watered': day(last),
        });
        await _seedLogs(tx, id, last, every, fertilized);
      }
    });
  }

  /// Son sulamadan geriye doğru, sulama aralığıyla yaklaşık 60 günlük geçmiş.
  /// Saatler her kayıtta biraz farklı olsun diye değiştiriliyor.
  static Future<void> _seedLogs(
    Transaction tx,
    int plantId,
    DateTime last,
    int every,
    bool fertilized,
  ) async {
    var k = 0;
    for (
      var d = last;
      DateTime.now().difference(d).inDays <= 60;
      d = d.subtract(Duration(days: every)), k++
    ) {
      final at = d.add(
        Duration(hours: 8 + (k * 5) % 13, minutes: (k * 17) % 60),
      );
      await tx.insert('care_logs', {
        'plant_id': plantId,
        'care_type': 'sulama',
        'done_at': at.toUtc().toIso8601String(),
      });
    }
    if (fertilized) {
      for (final ago in [12, 41]) {
        final at = DateTime.now()
            .subtract(Duration(days: ago))
            .copyWith(hour: 19, minute: 30);
        await tx.insert('care_logs', {
          'plant_id': plantId,
          'care_type': 'gubre',
          'done_at': at.toUtc().toIso8601String(),
        });
      }
    }
  }
}

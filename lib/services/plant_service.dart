import '../models/plant.dart';
import 'auth_service.dart';
import 'db.dart';

class PlantService {
  static int get _uid => AuthService.current!.id;

  static Future<List<Species>> species() async {
    final db = await Db.connection;
    final rows = await db.query('plant_species', orderBy: 'id');
    return rows.map(Species.fromMap).toList();
  }

  /// Kullanıcının bitkileri, türü ile birlikte (JOIN).
  /// Sulaması en yakın olan en üstte gelir.
  static Future<List<Plant>> myPlants() async {
    final db = await Db.connection;
    final rows = await db.rawQuery(
      '''
      SELECT p.id, p.nickname, p.location, p.water_interval, p.last_watered,
             s.name AS species_name, s.light, s.tip
      FROM plants p
      LEFT JOIN plant_species s ON s.id = p.species_id
      WHERE p.user_id = ?
      ORDER BY date(p.last_watered, '+' || p.water_interval || ' days')
      ''',
      [_uid],
    );
    return rows.map(Plant.fromMap).toList();
  }

  static Future<int> addPlant({
    required String nickname,
    required int speciesId,
    required String location,
    required int waterInterval,
    required DateTime lastWatered,
  }) async {
    final db = await Db.connection;
    return db.insert('plants', {
      'user_id': _uid,
      'species_id': speciesId,
      'nickname': nickname.trim(),
      'location': location.trim().isEmpty ? null : location.trim(),
      'water_interval': waterInterval,
      'last_watered': Db.day(lastWatered),
    });
  }

  /// Sulama kaydı ekleyip son sulama tarihini günceller.
  /// İki işlem tek transaction içinde: biri olmazsa diğeri de geri alınır (ACID).
  static Future<void> water(int plantId, {String? note}) async {
    final db = await Db.connection;
    await db.transaction((tx) async {
      await tx.insert('care_logs', {
        'plant_id': plantId,
        'care_type': 'sulama',
        'note': note,
        'done_at': DateTime.now().toUtc().toIso8601String(),
      });
      await tx.update(
        'plants',
        {'last_watered': Db.day(DateTime.now())},
        where: 'id = ? AND user_id = ?',
        whereArgs: [plantId, _uid],
      );
    });
  }

  static Future<void> fertilize(int plantId) async {
    final db = await Db.connection;
    await db.insert('care_logs', {
      'plant_id': plantId,
      'care_type': 'gubre',
      'done_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<List<CareLog>> logs(int plantId) async {
    final db = await Db.connection;
    final rows = await db.query(
      'care_logs',
      columns: ['care_type', 'note', 'done_at'],
      where: 'plant_id = ?',
      whereArgs: [plantId],
      orderBy: 'done_at DESC',
      limit: 20,
    );
    return rows.map(CareLog.fromMap).toList();
  }

  static Future<void> delete(int plantId) async {
    final db = await Db.connection;
    await db.delete(
      'plants',
      where: 'id = ? AND user_id = ?',
      whereArgs: [plantId, _uid],
    );
  }

  /// Profil ekranındaki sayılar
  static Future<Map<String, int>> stats() async {
    final db = await Db.connection;
    final monthStart = DateTime(DateTime.now().year, DateTime.now().month).toUtc().toIso8601String();
    final rows = await db.rawQuery(
      '''
      SELECT
        (SELECT COUNT(*) FROM plants WHERE user_id = ?) AS plant_count,
        (SELECT COUNT(*) FROM care_logs c JOIN plants p ON p.id = c.plant_id
           WHERE p.user_id = ? AND c.care_type = 'sulama' AND c.done_at >= ?) AS month_water
      ''',
      [_uid, _uid, monthStart],
    );
    final m = rows.first;
    return {
      'plants': m['plant_count'] as int,
      'water': m['month_water'] as int,
    };
  }
}

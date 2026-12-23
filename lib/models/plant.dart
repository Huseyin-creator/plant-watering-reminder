class Species {
  final int id;
  final String name;
  final int waterInterval;
  final String light;
  final String tip;

  Species({
    required this.id,
    required this.name,
    required this.waterInterval,
    required this.light,
    required this.tip,
  });

  factory Species.fromMap(Map<String, dynamic> m) => Species(
    id: m['id'] as int,
    name: m['name'] as String,
    waterInterval: m['water_interval'] as int,
    light: m['light'] as String,
    tip: m['tip'] as String,
  );
}

class Plant {
  final int id;
  final String nickname;
  final String? location;
  final int waterInterval;
  final DateTime lastWatered;
  final String speciesName;
  final String light;
  final String tip;

  Plant({
    required this.id,
    required this.nickname,
    required this.location,
    required this.waterInterval,
    required this.lastWatered,
    required this.speciesName,
    required this.light,
    required this.tip,
  });

  factory Plant.fromMap(Map<String, dynamic> m) {
    final raw = m['last_watered'];
    // SQLite tarihi 'YYYY-MM-DD' metni olarak tutar
    final d = raw is DateTime ? raw : DateTime.parse(raw as String);
    return Plant(
      id: m['id'] as int,
      nickname: m['nickname'] as String,
      location: m['location'] as String?,
      waterInterval: m['water_interval'] as int,
      lastWatered: DateTime(d.year, d.month, d.day),
      speciesName: (m['species_name'] as String?) ?? 'Diğer',
      light: (m['light'] as String?) ?? '-',
      tip: (m['tip'] as String?) ?? '',
    );
  }

  DateTime get nextWatering => lastWatered.add(Duration(days: waterInterval));

  /// Bugünden sonraki sulamaya kaç gün kaldı (eksi ise gecikmiş)
  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return nextWatering.difference(today).inDays;
  }
}

class CareLog {
  final String careType;
  final String? note;
  final DateTime doneAt;

  CareLog({required this.careType, required this.note, required this.doneAt});

  factory CareLog.fromMap(Map<String, dynamic> m) => CareLog(
    careType: m['care_type'] as String,
    note: m['note'] as String?,
    // UTC ISO-8601 metni, telefonun saatine çevrilir
    doneAt: (m['done_at'] is DateTime
            ? m['done_at'] as DateTime
            : DateTime.parse(m['done_at'] as String))
        .toLocal(),
  );
}

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/plant.dart';

/// Sulama günü gelen bitkiler için telefona yerel bildirim kurar.
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _reminderHour = 10; // bildirim sabah 10'da gelir

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'sulama',
      'Sulama hatırlatmaları',
      importance: Importance.high,
      priority: Priority.high,
    ),
    // Uygulama açıkken de afiş olarak görünsün
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
    ),
  );

  static bool _ready = false;

  /// Otomatik ekran görüntüsü testinde izin penceresi çıkmasın diye kapatılabilir.
  static bool enabled = true;

  /// Açılışta sadece saat dilimini kurar. Eklenti burada başlatılmaz, çünkü
  /// iOS'ta eklentiyi başlatmak (izin bayrakları kapalı olsa bile) izin penceresini açıyor.
  static Future<void> init() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
  }

  /// Eklentiyi ilk ihtiyaç anında başlatır; izin penceresi de o an (ilk bitki
  /// eklenirken ya da bildirim denenirken) çıkar.
  static Future<void> _ensureReady() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  /// Bitkinin bir sonraki sulama gününe bildirim kurar, eskisini siler.
  static Future<void> schedule(Plant plant) async {
    if (!enabled) return;
    await _ensureReady();
    await _plugin.cancel(id: plant.id);
    final d = plant.nextWatering;
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, d.year, d.month, d.day, _reminderHour);
    // Günü geçmiş ya da bugünün saati kaçmışsa: bir sonraki sabah 10.00'da hatırlat
    if (!when.isAfter(now)) {
      when = tz.TZDateTime(tz.local, now.year, now.month, now.day + 1, _reminderHour);
    }

    await _plugin.zonedSchedule(
      id: plant.id,
      scheduledDate: when,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: '${plant.nickname} susadı 💧',
      body: 'Bugün ${plant.nickname} (${plant.speciesName}) sulanma günü.',
    );
  }

  /// Uygulama açılınca bütün bitkilerin hatırlatmasını yeniden kurar
  /// (telefon yeniden başlatılmış ya da izin sonradan verilmiş olabilir).
  static Future<void> scheduleAll(List<Plant> plants) async {
    if (!enabled) return;
    for (final p in plants) {
      await schedule(p);
    }
  }

  static Future<void> cancel(int plantId) async {
    if (!enabled) return;
    await _ensureReady();
    await _plugin.cancel(id: plantId);
  }

  /// Profil ekranındaki "bildirimi dene" butonu için
  static Future<void> showTest() async {
    if (!enabled) return;
    await _ensureReady();
    await _plugin.show(
      id: 0,
      title: 'Can Suyu 🌱',
      body: 'Bildirimler çalışıyor, sulama günü geldiğinde haber vereceğiz.',
      notificationDetails: _details,
    );
  }
}

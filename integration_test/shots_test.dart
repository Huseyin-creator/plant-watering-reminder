// Rapor için ekran görüntüsü almak amacıyla geçici test (SHOT: satırlarını kabuk yakalar)
import 'package:can_suyu/main.dart' as app;
import 'package:can_suyu/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<void> wait(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> shot(WidgetTester t, String name, {int ms = 2500}) async {
  await wait(t, ms);
  // ignore: avoid_print
  print('SHOT:$name');
  await Future<void>.delayed(const Duration(seconds: 3));
  await t.pump();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ekranlar', (t) async {
    NotificationService.enabled = false;
    app.main();
    await wait(t, 3000);
    await shot(t, '01-giris', ms: 4000);

    await t.tap(find.text('Kayıt ol'));
    await wait(t, 1200);
    final reg = find.byType(TextFormField);
    await t.enterText(reg.at(0), 'Yusuf Ayık');
    await t.enterText(reg.at(1), 'yusuf@cansuyu.app');
    await wait(t, 300);
    FocusManager.instance.primaryFocus?.unfocus();
    await shot(t, '02-kayit');
    await t.state<NavigatorState>(find.byType(Navigator).first).maybePop();
    await wait(t, 1500);

    final login = find.byType(TextFormField);
    await t.enterText(login.at(0), 'huseyin@cansuyu.app');
    await t.enterText(login.at(1), 'cansuyu123');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t, 400);
    await t.tap(find.text('Giriş Yap'));
    await shot(t, '03-bitkilerim', ms: 4000);

    await t.tap(find.text('Monti').first);
    await shot(t, '04-detay', ms: 4500);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await shot(t, '05-detay-gecmis', ms: 1500);
    await t.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await wait(t, 800);
    await t.tap(find.byKey(const Key('task-water')));
    await shot(t, '06-sulama', ms: 700);
    await shot(t, '06b-sulandi', ms: 3000);
    await t.state<NavigatorState>(find.byType(Navigator).first).maybePop();
    await wait(t, 2000);

    await t.tap(find.text('Bitki Ekle'));
    await wait(t, 2000);
    final add = find.byType(TextFormField);
    await t.enterText(add.at(0), 'Minik Kaktüs');
    FocusManager.instance.primaryFocus?.unfocus();
    await shot(t, '07-bitki-ekle');
    await t.state<NavigatorState>(find.byType(Navigator).first).maybePop();
    await wait(t, 1500);

    await t.tap(find.text('Profil'));
    await shot(t, '08-profil', ms: 3000);
  }, timeout: const Timeout(Duration(minutes: 5)));
}

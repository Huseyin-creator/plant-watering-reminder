import 'package:can_suyu/models/plant.dart';
import 'package:can_suyu/widgets/due_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Plant _plant({required int wateredDaysAgo, required int interval}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return Plant(
    id: 1,
    nickname: 'Paşa',
    location: 'Salon',
    waterInterval: interval,
    lastWatered: today.subtract(Duration(days: wateredDaysAgo)),
    speciesName: 'Paşa kılıcı',
    light: 'Yarı gölge',
    tip: '',
  );
}

void main() {
  group('Plant.daysLeft', () {
    test('sulama günü gelmemişse kalan gün pozitif', () {
      expect(_plant(wateredDaysAgo: 2, interval: 7).daysLeft, 5);
    });

    test('bugün sulanacaksa 0, gecikmişse negatif', () {
      expect(_plant(wateredDaysAgo: 7, interval: 7).daysLeft, 0);
      expect(_plant(wateredDaysAgo: 10, interval: 7).daysLeft, -3);
    });
  });

  test('dueLabel metinleri', () {
    expect(dueLabel(0), 'Bugün');
    expect(dueLabel(4), '4 gün kaldı');
    expect(dueLabel(-2), '2 gün gecikti');
  });

  testWidgets('DueChip gecikmeyi kırmızı yazıyla gösterir', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DueChip(daysLeft: -3))));
    await tester.pump(const Duration(milliseconds: 300));
    final text = tester.widget<Text>(find.text('3 gün gecikti'));
    expect(text.style?.color, const Color(0xFFC23B32));
  });
}

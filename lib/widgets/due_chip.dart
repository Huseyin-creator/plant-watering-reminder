import 'package:flutter/material.dart';

import '../theme.dart';

/// Sulamaya kalan gün sayısını kısa metne çevirir.
String dueLabel(int daysLeft) {
  if (daysLeft == 0) return 'Bugün';
  if (daysLeft > 0) return '$daysLeft gün kaldı';
  return '${-daysLeft} gün gecikti';
}

/// Bitki kartındaki durum etiketi: gecikmişse kırmızı, bugünse açık yeşil, değilse nötr.
class DueChip extends StatelessWidget {
  final int daysLeft;

  const DueChip({super.key, required this.daysLeft});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (daysLeft) {
      < 0 => (AppColors.dangerSoft, AppColors.danger),
      0 => (AppColors.mist, AppColors.forest),
      _ => (AppColors.fog, AppColors.muted),
    };
    return AnimatedContainer(
      duration: Motion.color,
      curve: Motion.standard,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        dueLabel(daysLeft),
        style: TextStyle(
          color: fg,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

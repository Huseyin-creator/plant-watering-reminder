import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../services/notification_service.dart';
import '../services/plant_service.dart';
import '../theme.dart';
import '../widgets/due_chip.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/plant_scene.dart';

class PlantDetailScreen extends StatefulWidget {
  final Plant plant;
  const PlantDetailScreen({super.key, required this.plant});

  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen>
    with SingleTickerProviderStateMixin {
  late Plant _plant = widget.plant;
  List<CareLog>? _logs;
  bool _changed = false;
  bool _watering = false;
  bool _feeding = false;
  bool _waterDone = false;
  bool _fedDone = false;
  final _scroll = ScrollController();
  late final AnimationController _drops = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void initState() {
    super.initState();
    _loadLogs();
    // Kaydırınca üst çubuk düz renge geçer, başlıktaki içerik saatin altına girmez.
    // setState yalnızca eşik geçilince çağrılır.
    _scroll.addListener(() {
      final scrolled = _scroll.offset > 24;
      if (scrolled != _barSolid) setState(() => _barSolid = scrolled);
    });
  }

  bool _barSolid = false;

  @override
  void dispose() {
    _drops.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    try {
      final logs = await PlantService.logs(_plant.id);
      if (mounted) setState(() => _logs = logs);
    } catch (_) {
      if (mounted) setState(() => _logs = const []);
    }
  }

  void _fail() => ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Veritabanına bağlanılamadı.')));

  Future<void> _water() async {
    if (_watering) return;
    setState(() => _watering = true);
    final reduce = Motion.reduced(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // damlalar düşerken kayıt da yapılır, ikisi bitince ekran güncellenir
      await Future.wait([
        if (!reduce) _drops.forward(from: 0),
        PlantService.water(_plant.id),
      ]);
      final plants = await PlantService.myPlants();
      final updated = plants.where((p) => p.id == _plant.id);
      if (updated.isNotEmpty) {
        _plant = updated.first;
        await NotificationService.schedule(_plant);
      }
      _changed = true;
      _waterDone = true;
      await _loadLogs();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${_plant.nickname} sulandı. Sonraki sulama ${trDate(_plant.nextWatering)}.',
          ),
        ),
      );
    } catch (_) {
      _fail();
    } finally {
      _drops.reset();
      if (mounted) setState(() => _watering = false);
    }
  }

  Future<void> _fertilize() async {
    if (_feeding) return;
    setState(() => _feeding = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await PlantService.fertilize(_plant.id);
      _fedDone = true;
      await _loadLogs();
      messenger.showSnackBar(
        const SnackBar(content: Text('Gübreleme kaydedildi.')),
      );
    } catch (_) {
      _fail();
    } finally {
      if (mounted) setState(() => _feeding = false);
    }
  }

  /// Bugün bu bakım türünden kayıt var mı (ekran yeniden açılsa da doğru gösterir)
  bool _doneToday(String careType) {
    final now = DateTime.now();
    return _logs?.any(
          (l) =>
              l.careType == careType &&
              l.doneAt.year == now.year &&
              l.doneAt.month == now.month &&
              l.doneAt.day == now.day,
        ) ??
        false;
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bitkiyi sil?'),
        content: Text(
          '${_plant.nickname} ve bakım geçmişi silinecek. Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            key: const Key('confirm-delete'),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await PlantService.delete(_plant.id);
      await NotificationService.cancel(_plant.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${_plant.nickname} silindi.')),
      );
      navigator.pop(true);
    } catch (_) {
      _fail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final top = MediaQuery.paddingOf(context).top;
    final sceneSize = (width * 0.8).clamp(240.0, 330.0);
    final headerHeight = top + sceneSize + 36;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: _barSolid ? AppColors.fog : Colors.transparent,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          leading: BackButton(
            onPressed: () => Navigator.of(context).pop(_changed),
          ),
          actions: [
            PopupMenuButton<String>(
              key: const Key('detail-menu'),
              tooltip: 'Diğer',
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (_) => _delete(),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Bitkiyi sil',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: headerHeight,
                // Performans: 3D sahne (WebView) üzerinde opaklık/kaydırma efekti yok.
                // Başlık ekrandan çıkınca sahne durdurulup sabit görsele geçilir.
                child: AnimatedBuilder(
                  animation: _scroll,
                  builder: (context, _) {
                    final o = _scroll.hasClients ? _scroll.offset : 0.0;
                    return _Stage(
                      plant: _plant,
                      top: top,
                      sceneSize: sceneSize,
                      width: width,
                      drops: _drops,
                      scroll: _scroll,
                      sceneActive: o < headerHeight * 0.4,
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(child: _sheet()),
          ],
        ),
      ),
    );
  }

  Widget _sheet() {
    final logs = _logs;
    final meta = [
      _plant.speciesName,
      if ((_plant.location ?? '').isNotEmpty) _plant.location!,
    ].join(' · ');
    return Container(
      constraints: BoxConstraints(
        minHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        26,
        20,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.fog,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Color(0x14234823),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Entrance(
            distance: 20,
            child: Text(_plant.nickname, style: AppText.h1),
          ),
          const SizedBox(height: 4),
          Entrance(
            delay: const Duration(milliseconds: 60),
            distance: 12,
            child: Text(
              meta,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 16,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Entrance(
            delay: const Duration(milliseconds: 110),
            distance: 12,
            child: _CareTaskCard(
              water: _CareTask(
                key: const Key('task-water'),
                icon: Icons.water_drop_rounded,
                circle: AppColors.water,
                onCircle: Colors.white,
                label: 'Sulama',
                subtitle: dueLabel(_plant.daysLeft),
                doneText: 'Bugün sulandı',
                done: _waterDone || _doneToday('sulama'),
                busy: _watering,
                onCheck: _water,
              ),
              fertilize: _CareTask(
                key: const Key('task-fertilize'),
                icon: Icons.spa_rounded,
                circle: AppColors.fertilizeCircle,
                onCircle: AppColors.forest,
                label: 'Gübre',
                subtitle: 'ayda bir',
                doneText: 'Bugün gübrelendi',
                done: _fedDone || _doneToday('gubre'),
                busy: _feeding,
                onCheck: _fertilize,
              ),
            ),
          ),
          if (_plant.tip.isNotEmpty) ...[
            const SizedBox(height: 16),
            Entrance(
              delay: const Duration(milliseconds: 160),
              distance: 10,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.mist.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: AppColors.leaf,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bakım ipucu',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _plant.tip,
                            style: const TextStyle(height: 1.45),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 32),
          const Text('Bakım geçmişi', style: AppText.h2),
          const SizedBox(height: 12),
          if (logs == null)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.leaf),
              ),
            )
          else if (logs.isEmpty)
            const Text(
              'Henüz kayıt yok. Bakımı işaretlediğinde burada görünür.',
              style: TextStyle(color: AppColors.muted, height: 1.45),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: cardShadow,
              ),
              child: Column(
                children: [for (final log in logs) _LogRow(log: log)],
              ),
            ),
        ],
      ),
    );
  }
}

/// Sahne katmanı: disk, 3D saksı, su damlaları ve etrafında süzülen bilgi kartları
class _Stage extends StatelessWidget {
  final Plant plant;
  final double top;
  final double sceneSize;
  final double width;
  final Animation<double> drops;
  final ScrollController scroll;
  final bool sceneActive;

  const _Stage({
    required this.plant,
    required this.top,
    required this.sceneSize,
    required this.width,
    required this.drops,
    required this.scroll,
    this.sceneActive = true,
  });

  @override
  Widget build(BuildContext context) {
    final sceneTop = top + 12;
    final sceneLeft = (width - sceneSize) / 2;
    final chips = [
      (
        Icons.water_drop_rounded,
        AppColors.water,
        'Sulama',
        'her ${plant.waterInterval} gün',
        0.0,
      ),
      (
        Icons.wb_sunny_rounded,
        AppColors.fertilizeCircle,
        'Işık',
        plant.light,
        0.33,
      ),
      (
        Icons.event_rounded,
        AppColors.leaf,
        'Sonraki sulama',
        trDate(plant.nextWatering),
        0.66,
      ),
    ];
    final positions = [
      Offset(14, sceneTop + sceneSize * 0.18),
      Offset(width - 14, sceneTop + sceneSize * 0.42),
      Offset(14, sceneTop + sceneSize * 0.72),
    ];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: sceneLeft + sceneSize * 0.05,
          top: sceneTop + sceneSize * 0.05,
          child: SceneDisc(size: sceneSize * 0.9),
        ),
        Positioned(
          left: sceneLeft,
          top: sceneTop,
          child: Entrance(
            distance: 24,
            duration: const Duration(milliseconds: 700),
            child: PlantScene(size: sceneSize, active: sceneActive),
          ),
        ),
        Positioned(
          left: sceneLeft,
          top: sceneTop,
          child: WaterDrops(
            animation: drops,
            width: sceneSize,
            height: sceneSize,
          ),
        ),
        for (var i = 0; i < chips.length; i++)
          Positioned(
            left: i == 1 ? null : positions[i].dx,
            right: i == 1 ? width - positions[i].dx : null,
            top: positions[i].dy,
            child: Entrance(
              delay: staggerDelay(i + 1, baseMs: 220),
              distance: 8,
              // sabit çip: 3D sahnenin üstünde sürekli hareket her karede yeniden çizim demek
              child: _InfoChip(
                icon: chips[i].$1,
                tint: chips[i].$2,
                label: chips[i].$3,
                value: chips[i].$4,
              ),
            ),
          ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String label;
  final String value;

  const _InfoChip({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 176),
      padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        boxShadow: cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 17,
              color: tint == AppColors.fertilizeCircle
                  ? const Color(0xFFB8890A)
                  : tint,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.ink,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bir bakım satırının verisi: ikon dairesi, etiket, alt yazı ve sağdaki onay kutusu
class _CareTask {
  final Key key;
  final IconData icon;
  final Color circle;
  final Color onCircle;
  final String label;
  final String subtitle;
  final String doneText;
  final bool done;
  final bool busy;
  final VoidCallback onCheck;

  const _CareTask({
    required this.key,
    required this.icon,
    required this.circle,
    required this.onCircle,
    required this.label,
    required this.subtitle,
    required this.doneText,
    required this.done,
    required this.busy,
    required this.onCheck,
  });
}

/// "Bugün" bakım kartı: beyaz, 24 köşeli; iki satır, sağda yuvarlak onay kutusu.
class _CareTaskCard extends StatelessWidget {
  final _CareTask water;
  final _CareTask fertilize;

  const _CareTaskCard({required this.water, required this.fertilize});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 22, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Bugün', style: AppText.h2),
          const SizedBox(height: 10),
          _CareTaskRow(task: water),
          _CareTaskRow(task: fertilize),
        ],
      ),
    );
  }
}

class _CareTaskRow extends StatelessWidget {
  final _CareTask task;
  const _CareTaskRow({required this.task});

  @override
  Widget build(BuildContext context) {
    final t = task;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: t.circle, shape: BoxShape.circle),
            child: Icon(t.icon, size: 22, color: t.onCircle),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 17,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: Motion.fast,
                  switchInCurve: Motion.easeOut,
                  child: Text(
                    t.done ? t.doneText : t.subtitle,
                    key: ValueKey(t.done),
                    style: TextStyle(
                      fontSize: 14,
                      color: t.done ? AppColors.forest : AppColors.muted,
                      fontWeight: t.done ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _CheckCircle(task: t),
        ],
      ),
    );
  }
}

/// 40 px yuvarlak onay kutusu (dokunma alanı 48): basınca içi dolar ve tik gelir.
class _CheckCircle extends StatelessWidget {
  final _CareTask task;
  const _CheckCircle({required this.task});

  @override
  Widget build(BuildContext context) {
    final t = task;
    final enabled = !t.done && !t.busy;
    return Semantics(
      button: true,
      checked: t.done,
      label: '${t.label} yapıldı olarak işaretle',
      child: Pressable(
        onTap: enabled ? t.onCheck : null,
        scale: 0.9,
        child: GestureDetector(
          key: t.key,
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? t.onCheck : null,
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: AnimatedContainer(
                duration: Motion.color,
                curve: Motion.standard,
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.done ? AppColors.forest : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.forest, width: 1.5),
                ),
                child: AnimatedSwitcher(
                  duration: Motion.fast,
                  transitionBuilder: (c, a) => ScaleTransition(
                    scale: Tween(begin: 0.5, end: 1.0).animate(a),
                    child: FadeTransition(opacity: a, child: c),
                  ),
                  child: t.done
                      ? const Icon(
                          Icons.check_rounded,
                          key: ValueKey('done'),
                          size: 22,
                          color: Colors.white,
                        )
                      : t.busy
                      ? const SizedBox.square(
                          key: ValueKey('busy'),
                          dimension: 18,
                          child: Padding(
                            padding: EdgeInsets.all(0),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.forest,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey('idle')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  final CareLog log;
  const _LogRow({required this.log});

  @override
  Widget build(BuildContext context) {
    final isWater = log.careType == 'sulama';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isWater ? AppColors.waterSoft : AppColors.fertilizeSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isWater ? Icons.water_drop_rounded : Icons.spa_rounded,
              size: 20,
              color: isWater ? AppColors.water : const Color(0xFFB8890A),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isWater ? 'Sulandı' : 'Gübrelendi',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          Text(
            trDateTime(log.doneAt),
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

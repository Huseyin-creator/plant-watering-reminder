import 'dart:async';

import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/plant_service.dart';
import '../theme.dart';
import '../widgets/due_chip.dart';
import '../widgets/motion_widgets.dart';
import 'add_plant_screen.dart';
import 'plant_detail_screen.dart';
import 'profile_screen.dart';

/// Alt gezinme çubuklu ana ekran: Bitkilerim / Profil
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final reduce = Motion.reduced(context);
    return Scaffold(
      body: AnimatedSwitcher(
        duration: reduce ? Duration.zero : Motion.fast,
        switchInCurve: Motion.easeOut,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (current, previous) =>
            Stack(children: [...previous, ?current]),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.985, end: 1.0).animate(anim),
            child: child,
          ),
        ),
        child: _tab == 0
            ? const PlantsTab(key: ValueKey('plants'))
            : const ProfileScreen(key: ValueKey('profile')),
      ),
      floatingActionButton: _tab == 0 ? const _AddButton() : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            key: Key('nav-plants'),
            icon: Icon(Icons.local_florist_outlined),
            selectedIcon: Icon(Icons.local_florist),
            label: 'Bitkilerim',
          ),
          NavigationDestination(
            key: Key('nav-profile'),
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton();

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () {},
      child: FloatingActionButton.extended(
        key: const Key('fab-add'),
        backgroundColor: AppColors.forest,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        onPressed: () async {
          final added = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const AddPlantScreen()),
          );
          if (added == true && context.mounted) PlantsTab.reload(context);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Bitki Ekle',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }
}

class PlantsTab extends StatefulWidget {
  const PlantsTab({super.key});

  /// FAB gibi dışarıdaki bir yerden listeyi yeniletmek için
  static void reload(BuildContext context) => _PlantsTabState._active?._load();

  @override
  State<PlantsTab> createState() => _PlantsTabState();
}

class _PlantsTabState extends State<PlantsTab> {
  static _PlantsTabState? _active;
  final _scroll = ScrollController();
  List<Plant>? _plants;
  bool _failed = false;
  final Set<int> _watering = {};

  @override
  void initState() {
    super.initState();
    _active = this;
    _load();
  }

  @override
  void dispose() {
    if (_active == this) _active = null;
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await PlantService.myPlants();
      if (mounted) {
        setState(() {
          _plants = list;
          _failed = false;
        });
      }
      // ilk açılışta bildirim izni burada istenir, sonra hatırlatmalar kurulur
      unawaited(NotificationService.scheduleAll(list).catchError((_) {}));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _quickWater(Plant p) async {
    setState(() => _watering.add(p.id));
    final messenger = ScaffoldMessenger.of(context);
    try {
      await PlantService.water(p.id);
      final list = await PlantService.myPlants();
      final updated = list.where((x) => x.id == p.id);
      if (updated.isNotEmpty) await NotificationService.schedule(updated.first);
      await Future.delayed(
        const Duration(milliseconds: 450),
      ); // onay işareti görünsün
      if (!mounted) return;
      setState(() => _plants = list);
      messenger.showSnackBar(SnackBar(content: Text('${p.nickname} sulandı.')));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Veritabanına bağlanılamadı.')),
      );
    } finally {
      if (mounted) setState(() => _watering.remove(p.id));
    }
  }

  Future<void> _open(Plant p) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PlantDetailScreen(plant: p)),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final firstName = (AuthService.current?.fullName ?? '').split(' ').first;
    final plants = _plants;

    final Widget body;
    if (_failed && plants == null) {
      body = _Message(
        title: 'Bitkiler yüklenemedi',
        text: 'Veritabanı bağlantısını kontrol edip tekrar dene.',
        action: OutlinedButton(
          onPressed: _load,
          child: const Text('Tekrar dene'),
        ),
      );
    } else if (plants == null) {
      body = const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Center(child: CircularProgressIndicator(color: AppColors.leaf)),
      );
    } else if (plants.isEmpty) {
      body = Entrance(
        delay: const Duration(milliseconds: 140),
        child: _Message(
          image: true,
          title: 'Henüz bitki yok',
          text: 'İlk bitkini ekle, sulama gününü biz hatırlatalım.',
        ),
      );
    } else {
      body = Column(
        children: [
          for (var i = 0; i < plants.length; i++)
            Entrance(
              key: ValueKey(plants[i].id),
              delay: staggerDelay(i, baseMs: 160),
              distance: i == 0 ? 18 : 12,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PlantCard(
                  plant: plants[i],
                  busy: _watering.contains(plants[i].id),
                  onTap: () => _open(plants[i]),
                  onWater: () => _quickWater(plants[i]),
                ),
              ),
            ),
        ],
      );
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.forest,
        onRefresh: _load,
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            // Kaydırınca selamlama yarı hızda yukarı kayar ve söner (paralaks)
            AnimatedBuilder(
              animation: _scroll,
              builder: (context, child) {
                final o = _scroll.hasClients
                    ? _scroll.offset.clamp(0.0, 120.0)
                    : 0.0;
                return Opacity(
                  opacity: 1 - o / 160,
                  child: Transform.translate(
                    offset: Offset(0, o * 0.45),
                    child: child,
                  ),
                );
              },
              child: Entrance(
                distance: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trDate(DateTime.now()),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('Merhaba, $firstName', style: AppText.h1),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (plants != null && plants.isNotEmpty) ...[
              Entrance(
                delay: const Duration(milliseconds: 80),
                distance: 16,
                child: _TodayCard(plants: plants),
              ),
              const SizedBox(height: 24),
              const Text('Bitkilerim', style: AppText.h2),
              const SizedBox(height: 12),
            ],
            body,
          ],
        ),
      ),
    );
  }
}

/// "Bugün" özeti: bugün ya da daha önce sulanması gereken bitkiler
class _TodayCard extends StatelessWidget {
  final List<Plant> plants;
  const _TodayCard({required this.plants});

  @override
  Widget build(BuildContext context) {
    final due = plants.where((p) => p.daysLeft <= 0).length;
    final late = plants.where((p) => p.daysLeft < 0).length;
    final title = due == 0
        ? 'Bugün sulanacak bitki yok'
        : '$due bitki su bekliyor';
    final sub = due == 0
        ? 'Sıradaki sulama ${dueLabel(plants.first.daysLeft).replaceFirst('kaldı', 'sonra')}.'
        : late > 0
        ? '$late tanesinin günü geçti, önce onlarla başla.'
        : 'Hepsinin günü bugün.';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bugün',
                  style: TextStyle(
                    color: Color(0xB3FFFFFF),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppText.display,
                    fontWeight: FontWeight.w600,
                    fontSize: 23,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sub,
                  style: const TextStyle(
                    color: Color(0xCCFFFFFF),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.water,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$due',
              style: const TextStyle(
                fontFamily: AppText.display,
                fontWeight: FontWeight.w600,
                fontSize: 28,
                color: Colors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlantCard extends StatelessWidget {
  final Plant plant;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onWater;

  const _PlantCard({
    required this.plant,
    required this.busy,
    required this.onTap,
    required this.onWater,
  });

  @override
  Widget build(BuildContext context) {
    final d = plant.daysLeft;
    final ringColor = d < 0
        ? AppColors.danger
        : (d == 0 ? AppColors.water : AppColors.leaf);
    // halka: bir sonraki sulamaya ne kadar yaklaşıldığı
    final progress = (1 - d / plant.waterInterval).clamp(0.04, 1.0);
    final meta = [
      plant.speciesName,
      if ((plant.location ?? '').isNotEmpty) plant.location!,
    ].join(' · ');

    return Pressable(
      onTap: onTap,
      scale: 0.98,
      // gölge dıştaki kutuda: içerideki beyaz yüzeyin üstüne binmesin
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: cardShadow,
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 52,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: progress),
                          duration: Motion.enter,
                          curve: Motion.easeOut,
                          builder: (_, v, _) => CircularProgressIndicator(
                            value: v,
                            strokeWidth: 4,
                            strokeCap: StrokeCap.round,
                            color: ringColor,
                            backgroundColor: AppColors.fog,
                          ),
                        ),
                        const Icon(
                          Icons.eco_rounded,
                          color: AppColors.leaf,
                          size: 24,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plant.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DueChip(daysLeft: d),
                      ],
                    ),
                  ),
                  _QuickWater(
                    busy: busy,
                    onPressed: onWater,
                    name: plant.nickname,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Karttaki hızlı sulama düğmesi: basınca damla onay işaretine döner.
class _QuickWater extends StatelessWidget {
  final bool busy;
  final VoidCallback onPressed;
  final String name;

  const _QuickWater({
    required this.busy,
    required this.onPressed,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: busy ? null : onPressed,
      scale: 0.9,
      child: Semantics(
        button: true,
        label: '$name sulandı olarak işaretle',
        child: InkResponse(
          onTap: busy ? null : onPressed,
          radius: 30,
          child: AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.easeOut,
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: busy ? AppColors.water : AppColors.waterSoft,
              shape: BoxShape.circle,
            ),
            child: AnimatedSwitcher(
              duration: Motion.fast,
              transitionBuilder: (c, a) => ScaleTransition(
                scale: Tween(begin: 0.6, end: 1.0).animate(a),
                child: FadeTransition(opacity: a, child: c),
              ),
              child: busy
                  ? const Icon(
                      Icons.check_rounded,
                      key: ValueKey('ok'),
                      color: Colors.white,
                    )
                  : const Icon(
                      Icons.water_drop_rounded,
                      key: ValueKey('drop'),
                      color: AppColors.water,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String title;
  final String text;
  final Widget? action;
  final bool image;

  const _Message({
    required this.title,
    required this.text,
    this.action,
    this.image = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          if (image) Image.asset('assets/images/plant_poster.png', height: 190),
          const SizedBox(height: 8),
          Text(title, style: AppText.h2, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 15,
              height: 1.45,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

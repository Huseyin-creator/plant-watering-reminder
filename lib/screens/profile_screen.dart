import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/plant_service.dart';
import '../theme.dart';
import '../widgets/motion_widgets.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, int>? _stats;

  @override
  void initState() {
    super.initState();
    PlantService.stats()
        .then((s) {
          if (mounted) setState(() => _stats = s);
        })
        .catchError((_) {
          if (mounted) setState(() => _stats = const {});
        });
  }

  Future<void> _testNotification() async {
    await NotificationService.showTest();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Deneme bildirimi gönderildi.')),
    );
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.current;
    final name = user?.fullName ?? '';
    final initials = name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p.characters.first.toUpperCase())
        .join();
    final stats = _stats;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Entrance(
            distance: 20,
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.forest,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontFamily: AppText.display,
                      fontWeight: FontWeight.w600,
                      fontSize: 24,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: AppText.h2,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(color: AppColors.muted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Entrance(
            delay: const Duration(milliseconds: 70),
            distance: 14,
            child: Row(
              children: [
                Expanded(
                  child: _StatTile(
                    value: stats?['plants'],
                    label: 'bitki',
                    icon: Icons.eco_rounded,
                    bg: AppColors.mist,
                    fg: AppColors.forest,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    value: stats?['water'],
                    label: 'bu ay sulama',
                    icon: Icons.water_drop_rounded,
                    bg: AppColors.waterSoft,
                    fg: AppColors.water,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Entrance(
            delay: const Duration(milliseconds: 125),
            distance: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Bildirimler', style: AppText.h2),
                const SizedBox(height: 6),
                const Text(
                  'Sulama günü gelen bitkiler için sabah 10.00\'da hatırlatma gelir.',
                  style: TextStyle(color: AppColors.muted, height: 1.45),
                ),
                const SizedBox(height: 14),
                Pressable(
                  onTap: () {},
                  child: OutlinedButton.icon(
                    key: const Key('btn-test-notification'),
                    onPressed: _testNotification,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('Bildirimi dene'),
                  ),
                ),
                const SizedBox(height: 12),
                Pressable(
                  onTap: () {},
                  child: TextButton.icon(
                    key: const Key('btn-logout'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Çıkış yap'),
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

class _StatTile extends StatelessWidget {
  final int? value;
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;

  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg),
          const SizedBox(height: 14),
          // sayı gelince 0'dan yukarı sayar
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (value ?? 0).toDouble()),
            duration: Motion.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: Motion.easeOut,
            builder: (_, v, _) => Text(
              value == null ? '–' : v.round().toString(),
              style: TextStyle(
                fontFamily: AppText.display,
                fontWeight: FontWeight.w600,
                fontSize: 38,
                height: 1,
                color: fg,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: fg, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

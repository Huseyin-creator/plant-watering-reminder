import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../services/notification_service.dart';
import '../services/plant_service.dart';
import '../theme.dart';
import '../widgets/motion_widgets.dart';

class AddPlantScreen extends StatefulWidget {
  const AddPlantScreen({super.key});

  @override
  State<AddPlantScreen> createState() => _AddPlantScreenState();
}

class _AddPlantScreenState extends State<AddPlantScreen> {
  final _form = GlobalKey<FormState>();
  final _nickname = TextEditingController();
  final _location = TextEditingController();
  List<Species>? _species;
  Species? _selected;
  int _interval = 7;
  DateTime _lastWatered = DateTime.now();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadSpecies();
  }

  @override
  void dispose() {
    _nickname.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _loadSpecies() async {
    try {
      final list = await PlantService.species();
      if (mounted) setState(() => _species = list);
    } catch (_) {
      if (!mounted) return;
      setState(() => _species = const []);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veritabanına bağlanılamadı.')),
      );
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastWatered,
      firstDate: now.subtract(const Duration(days: 60)),
      lastDate: now,
      helpText: 'Son sulama tarihi',
    );
    if (picked != null) setState(() => _lastWatered = picked);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final id = await PlantService.addPlant(
        nickname: _nickname.text,
        speciesId: _selected!.id,
        location: _location.text,
        waterInterval: _interval,
        lastWatered: _lastWatered,
      );
      final plants = await PlantService.myPlants();
      final added = plants.where((p) => p.id == id);
      if (added.isNotEmpty) await NotificationService.schedule(added.first);
      messenger.showSnackBar(
        SnackBar(content: Text('${_nickname.text.trim()} eklendi.')),
      );
      navigator.pop(true);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Veritabanına bağlanılamadı.')),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final species = _species;
    final sections = <Widget>[
      TextFormField(
        key: const Key('add-nickname'),
        controller: _nickname,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Bitkinin adı',
          hintText: 'Örn. Salondaki Paşa',
        ),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? 'Bitkine bir ad ver.' : null,
      ),
      DropdownButtonFormField<Species>(
        key: const Key('add-species'),
        initialValue: _selected,
        isExpanded: true,
        borderRadius: BorderRadius.circular(12),
        decoration: InputDecoration(
          labelText: 'Tür',
          helperText: species == null ? 'Türler yükleniyor…' : null,
        ),
        items: [
          for (final s in species ?? const <Species>[])
            DropdownMenuItem(
              value: s,
              child: Text(s.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (s) => setState(() {
          _selected = s;
          if (s != null) _interval = s.waterInterval;
        }),
        validator: (v) => v == null ? 'Bir tür seç.' : null,
      ),
      // Tür seçilince ışık ihtiyacı ve ipucu açılır
      AnimatedSize(
        duration: Motion.fast,
        curve: Motion.easeOut,
        alignment: Alignment.topCenter,
        child: _selected == null
            ? const SizedBox(width: double.infinity)
            : _SpeciesInfo(key: ValueKey(_selected!.id), species: _selected!),
      ),
      TextFormField(
        key: const Key('add-location'),
        controller: _location,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Konum (isteğe bağlı)',
          hintText: 'Örn. Salon, pencere önü',
        ),
      ),
      _IntervalField(
        value: _interval,
        onChanged: (v) => setState(() => _interval = v),
      ),
      _Tile(
        icon: Icons.event_rounded,
        label: 'Son sulama',
        value: trDate(_lastWatered),
        onTap: _pickDate,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Bitki Ekle')),
      body: SafeArea(
        top: false,
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              for (var i = 0; i < sections.length; i++) ...[
                Entrance(
                  delay: staggerDelay(i),
                  distance: i == 0 ? 16 : 10,
                  child: sections[i],
                ),
                const SizedBox(height: 14),
              ],
              const SizedBox(height: 8),
              Pressable(
                onTap: _busy ? null : () {},
                child: FilledButton(
                  key: const Key('add-save'),
                  onPressed: _busy ? null : _save,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Bitkiyi kaydet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpeciesInfo extends StatelessWidget {
  final Species species;
  const _SpeciesInfo({super.key, required this.species});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.wb_sunny_outlined,
                size: 18,
                color: AppColors.forest,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Işık: ${species.light}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (species.tip.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              species.tip,
              style: const TextStyle(height: 1.45, color: AppColors.forest),
            ),
          ],
        ],
      ),
    );
  }
}

class _IntervalField extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const _IntervalField({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x1F234823)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.water_drop_rounded,
                color: AppColors.water,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Sulama sıklığı',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                'her $value gün',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.water,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.water,
              thumbColor: AppColors.water,
              inactiveTrackColor: AppColors.waterSoft,
              overlayColor: AppColors.water.withValues(alpha: 0.12),
            ),
            child: Slider(
              value: value.toDouble(),
              min: 1,
              max: 30,
              divisions: 29,
              label: '$value gün',
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  const _Tile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x1F234823)),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.forest, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

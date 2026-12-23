import 'dart:async';

import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme.dart';

const _modelAsset = 'assets/models/houseplant.glb';
const _posterAsset = 'assets/images/plant_poster.png';
const _cameraOrbit = '30deg 72deg 105%';

/// Model yüklenince Flutter'a haber veren küçük betik (poster ancak o zaman kaybolur).
const _readyJs = '''
(function () {
  function hook() {
    var mv = document.querySelector('model-viewer');
    if (!mv) { return setTimeout(hook, 60); }
    function ok() { setTimeout(function () { SceneReady.postMessage('ok'); }, 150); }
    if (mv.loaded) { ok(); } else { mv.addEventListener('load', ok); }
  }
  hook();
})();
''';

/// Gerçek 3D saksı sahnesi (glTF + Google model-viewer, WebGL).
///
/// - Geç yüklenir: ekran girişi bittikten sonra açılır, o zamana kadar aynı boyutta poster görünür.
/// - Sayfa üstte değilse (başka sayfa açıldıysa) WebView tamamen kaldırılır: aynı anda tek sahne.
/// - "Hareketi azalt" açıksa sahne hiç açılmaz, sabit görsel kalır.
class PlantScene extends StatefulWidget {
  final double size;
  final bool interactive;

  /// false olunca sahne durdurulur, yerine sabit görsel gösterilir
  final bool active;

  const PlantScene({
    super.key,
    required this.size,
    this.interactive = true,
    this.active = true,
  });

  @override
  State<PlantScene> createState() => _PlantSceneState();
}

class _PlantSceneState extends State<PlantScene> {
  bool _armed = false;
  bool _ready = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _armed = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = Motion.reduced(context);
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    final live = _armed && current && !reduce && widget.active;
    if (!live) {
      _ready = false; // sahne kalktıysa tekrar açılınca posterden başlasın
    }

    return Semantics(
      label: 'Saksıdaki bitkinin 3 boyutlu modeli',
      image: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (live)
              ModelViewer(
                key: const ValueKey('plant-scene'),
                src: _modelAsset,
                alt: 'Saksı bitkisi',
                backgroundColor: Colors.transparent,
                cameraControls: widget.interactive,
                disableZoom: true,
                disablePan: true,
                disableTap: true,
                touchAction: TouchAction.panY,
                interactionPrompt: InteractionPrompt.none,
                autoRotate: true,
                autoRotateDelay: 0,
                rotationPerSecond: '16deg',
                cameraOrbit: _cameraOrbit,
                minCameraOrbit: 'auto 55deg auto',
                maxCameraOrbit: 'auto 85deg auto',
                shadowIntensity:
                    0, // gölge ayrı bir çizim geçişi, performans için kapalı
                exposure: 1.05,
                relatedJs: _readyJs,
                // Güvenlik: 3D sahnenin WebView'i yalnızca uygulamanın kendi yerel
                // sunucusunu (127.0.0.1) açabilir, dış sitelere gidiş engellenir.
                onWebViewCreated: (controller) {
                  controller.setNavigationDelegate(
                    NavigationDelegate(
                      onNavigationRequest: (request) {
                        final uri = Uri.tryParse(request.url);
                        final local =
                            uri != null &&
                            (uri.host == '127.0.0.1' ||
                                uri.host == 'localhost' ||
                                uri.scheme == 'about' ||
                                uri.scheme == 'data' ||
                                uri.scheme == 'blob');
                        if (!local) {
                          debugPrint(
                            'CanSuyu: 3D sahnede dış adres engellendi: ${request.url}',
                          );
                          return NavigationDecision.prevent;
                        }
                        return NavigationDecision.navigate;
                      },
                    ),
                  );
                },
                javascriptChannels: {
                  JavascriptChannel(
                    'SceneReady',
                    onMessageReceived: (_) {
                      if (mounted && !_ready) setState(() => _ready = true);
                    },
                  ),
                },
              ),
            IgnorePointer(
              ignoring: _ready,
              child: AnimatedOpacity(
                opacity: _ready ? 0 : 1,
                duration: const Duration(milliseconds: 320),
                curve: Motion.easeOut,
                child: Image.asset(_posterAsset, fit: BoxFit.contain),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Suladım" sonrası saksının üstüne düşen damlalar ve topraktaki halka.
/// Yalnızca transform ve opacity kullanır.
class WaterDrops extends StatelessWidget {
  final Animation<double> animation;
  final double width;
  final double height;

  const WaterDrops({
    super.key,
    required this.animation,
    required this.width,
    required this.height,
  });

  // x konumu (genişliğin oranı), başlangıç gecikmesi (0-1), boy
  static const _drops = [
    (0.47, 0.00, 22.0),
    (0.40, 0.06, 16.0),
    (0.55, 0.10, 18.0),
    (0.44, 0.17, 14.0),
    (0.52, 0.22, 20.0),
    (0.37, 0.27, 12.0),
    (0.58, 0.30, 13.0),
  ];

  @override
  Widget build(BuildContext context) {
    final impactY = height * 0.52;
    return IgnorePointer(
      child: SizedBox(
        width: width,
        height: height,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final t = animation.value;
            if (t == 0 || t == 1) return const SizedBox.shrink();
            final children = <Widget>[];
            for (final (x, delay, size) in _drops) {
              final p = ((t - delay) / 0.55).clamp(0.0, 1.0);
              if (p <= 0 || p >= 1) continue;
              final fall = p * p; // yerçekimi gibi hızlanarak düşer
              final opacity = p < 0.12
                  ? p / 0.12
                  : (p > 0.85 ? (1 - p) / 0.15 : 1.0);
              children.add(
                Positioned(
                  left: width * x - size / 2,
                  top: 0,
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.translate(
                      offset: Offset(0, -size + fall * (impactY + size)),
                      child: Icon(
                        Icons.water_drop_rounded,
                        size: size,
                        color: AppColors.water,
                      ),
                    ),
                  ),
                ),
              );
            }
            // toprağa değince yayılan halka
            final r = ((t - 0.45) / 0.55).clamp(0.0, 1.0);
            if (r > 0 && r < 1) {
              children.add(
                Positioned(
                  left: width / 2 - 60,
                  top: impactY - 14,
                  child: Opacity(
                    opacity: (1 - r) * 0.7,
                    child: Transform.scale(
                      scaleX: 0.5 + r * 1.1,
                      scaleY: 0.5 + r * 1.1,
                      child: Container(
                        width: 120,
                        height: 28,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.all(
                            Radius.elliptical(60, 14),
                          ),
                          border: Border.all(
                            color: AppColors.water,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            return Stack(clipBehavior: Clip.none, children: children);
          },
        ),
      ),
    );
  }
}

/// 3D sahnenin arkasındaki büyük açık yeşil disk (sera camı hissi).
class SceneDisc extends StatelessWidget {
  final double size;
  const SceneDisc({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 0.75,
          colors: [Colors.white.withValues(alpha: 0.9), AppColors.mist],
          stops: const [0, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.forest.withValues(alpha: 0.06),
            blurRadius: 0,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

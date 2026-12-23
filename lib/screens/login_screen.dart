import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/plant_scene.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final error = await AuthService.login(_email.text, _password.text);
      if (!mounted) return;
      if (error != null) {
        messenger.showSnackBar(SnackBar(content: Text(error)));
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (_) => false,
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Veritabanına bağlanılamadı.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final sceneSize = (width * 0.78).clamp(240.0, 340.0);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sahne: disk + gerçek 3D saksı, başlık diskin altına biner
                SizedBox(
                  height: sceneSize + 8,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Entrance(
                        distance: 0,
                        duration: const Duration(milliseconds: 700),
                        child: SceneDisc(size: sceneSize * 0.92),
                      ),
                      Entrance(
                        delay: const Duration(milliseconds: 80),
                        distance: 26,
                        duration: const Duration(milliseconds: 800),
                        child: PlantScene(size: sceneSize),
                      ),
                    ],
                  ),
                ),
                Entrance(
                  delay: const Duration(milliseconds: 180),
                  distance: 22,
                  child: const Text('Can Suyu', style: AppText.hero),
                ),
                const SizedBox(height: 8),
                Entrance(
                  delay: const Duration(milliseconds: 260),
                  distance: 14,
                  child: const Text(
                    'Bitkilerinin sulama gününü unutma. Zamanı gelince haber verelim.',
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Entrance(
                  delay: const Duration(milliseconds: 320),
                  distance: 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: const Key('login-email'),
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'E-posta'),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Geçerli bir e-posta yaz.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('login-password'),
                        controller: _password,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(labelText: 'Şifre'),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Şifreni yaz.' : null,
                      ),
                      const SizedBox(height: 20),
                      Pressable(
                        onTap: _busy ? null : () {},
                        child: FilledButton(
                          key: const Key('login-submit'),
                          onPressed: _busy ? null : _submit,
                          child: _busy
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Giriş Yap'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Hesabın yok mu?',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          TextButton(
                            key: const Key('go-register'),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const RegisterScreen(),
                              ),
                            ),
                            child: const Text('Kayıt ol'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

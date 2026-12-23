import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/motion_widgets.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _password2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final error = await AuthService.register(
        _name.text,
        _email.text,
        _password.text,
      );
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
    final fields = <Widget>[
      TextFormField(
        key: const Key('reg-name'),
        controller: _name,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        decoration: const InputDecoration(labelText: 'Ad Soyad'),
        validator: (v) => (v == null || v.trim().length < 3)
            ? 'Adını ve soyadını yaz.'
            : null,
      ),
      TextFormField(
        key: const Key('reg-email'),
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.email],
        decoration: const InputDecoration(labelText: 'E-posta'),
        validator: (v) =>
            (v == null || !RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim()))
            ? 'Geçerli bir e-posta yaz.'
            : null,
      ),
      TextFormField(
        key: const Key('reg-password'),
        controller: _password,
        obscureText: true,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: 'Şifre',
          helperText: 'En az 6 karakter',
        ),
        validator: (v) => (v == null || v.length < 6)
            ? 'Şifre en az 6 karakter olmalı.'
            : null,
      ),
      TextFormField(
        key: const Key('reg-password2'),
        controller: _password2,
        obscureText: true,
        onFieldSubmitted: (_) => _submit(),
        decoration: const InputDecoration(labelText: 'Şifre tekrar'),
        validator: (v) => v != _password.text ? 'Şifreler aynı değil.' : null,
      ),
    ];

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Entrance(
                  distance: 22,
                  child: Text('Hesap oluştur', style: AppText.h1),
                ),
                const SizedBox(height: 8),
                const Entrance(
                  delay: Duration(milliseconds: 70),
                  distance: 12,
                  child: Text(
                    'Bitkilerini ekle, sulama günlerini biz takip edelim.',
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                for (var i = 0; i < fields.length; i++) ...[
                  Entrance(
                    delay: staggerDelay(i, baseMs: 120),
                    distance: 10,
                    child: fields[i],
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 12),
                Pressable(
                  onTap: _busy ? null : () {},
                  child: FilledButton(
                    key: const Key('reg-submit'),
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Kayıt ol'),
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

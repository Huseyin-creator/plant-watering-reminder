import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'db.dart';

class AppUser {
  final int id;
  final String fullName;
  final String email;
  AppUser(this.id, this.fullName, this.email);
}

/// Kayıt, giriş ve oturum işlemleri.
/// Şifreler düz metin olarak değil, rastgele tuz (salt) ile SHA-256 özeti olarak saklanır.
class AuthService {
  static AppUser? current;

  static String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt$password')).toString();

  static String _newSalt() {
    final r = Random.secure();
    return List.generate(
      16,
      (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static Future<String?> register(
    String name,
    String email,
    String password,
  ) async {
    final conn = await Db.connection;
    final mail = email.trim().toLowerCase();
    final exists = await conn.query(
      'users',
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [mail],
    );
    if (exists.isNotEmpty) return 'Bu e-posta ile zaten bir hesap var.';

    final salt = _newSalt();
    final id = await conn.insert('users', {
      'full_name': name.trim(),
      'email': mail,
      'password_hash': _hash(password, salt),
      'salt': salt,
    });
    await _saveSession(AppUser(id, name.trim(), mail));
    return null;
  }

  static Future<String?> login(String email, String password) async {
    final conn = await Db.connection;
    final res = await conn.query(
      'users',
      columns: ['id', 'full_name', 'email', 'password_hash', 'salt'],
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
    );
    if (res.isEmpty) return 'E-posta veya şifre hatalı.';
    final row = res.first;
    if (_hash(password, row['salt'] as String) != row['password_hash']) {
      return 'E-posta veya şifre hatalı.';
    }
    await _saveSession(
      AppUser(
        row['id'] as int,
        row['full_name'] as String,
        row['email'] as String,
      ),
    );
    return null;
  }

  static Future<void> _saveSession(AppUser u) async {
    current = u;
    final p = await SharedPreferences.getInstance();
    await p.setInt('uid', u.id);
    await p.setString('name', u.fullName);
    await p.setString('email', u.email);
  }

  /// Uygulama açılırken önceki oturumu geri yükler.
  static Future<bool> restore() async {
    final p = await SharedPreferences.getInstance();
    final id = p.getInt('uid');
    if (id == null) return false;
    current = AppUser(
      id,
      p.getString('name') ?? '',
      p.getString('email') ?? '',
    );
    return true;
  }

  static Future<void> logout() async {
    current = null;
    final p = await SharedPreferences.getInstance();
    await p.clear();
  }
}
